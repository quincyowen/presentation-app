import Foundation
import Metal
import PresentationCore
import QuartzCore

/// Generates a worship-style background on the GPU. The same shader fills NDI and the thumbnails.
final class MotionRenderer {
    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let pipeline: MTLComputePipelineState
    private var previous: MotionChoice?
    private var switchedAt = CACurrentMediaTime()

    init(device: MTLDevice) throws {
        self.device = device
        guard let queue = device.makeCommandQueue() else { throw MotionRenderError.device }
        self.queue = queue
        let library = try device.makeLibrary(source: MotionShader.source, options: nil)
        guard let function = library.makeFunction(name: "motion_background") else { throw MotionRenderError.shader }
        pipeline = try device.makeComputePipelineState(function: function)
    }

    func encode(encoder: MTLComputeCommandEncoder, texture: MTLTexture, choice: MotionChoice, time: CFTimeInterval) -> MotionUniforms {
        let current = choice.clamped()
        if previous?.look != current.look || previous?.videoPath != current.videoPath {
            if previous != nil { switchedAt = time }
            if previous == nil { previous = current }
        }
        let mix = Float(MotionCrossfade.mix(elapsed: time - switchedAt))
        if mix >= 1 { previous = current }
        var uniforms = MotionUniforms(current: current, previous: previous ?? current, mix: mix, time: Float(time))
        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(texture, index: 0)
        encoder.setBytes(&uniforms, length: MemoryLayout<MotionUniforms>.stride, index: 0)
        let w = pipeline.threadExecutionWidth
        let h = max(1, pipeline.maxTotalThreadsPerThreadgroup / w)
        encoder.dispatchThreads(
            MTLSize(width: texture.width, height: texture.height, depth: 1),
            threadsPerThreadgroup: MTLSize(width: w, height: h, depth: 1)
        )
        return uniforms
    }

    /// One still frame for a picker thumbnail. Does not affect the live crossfade.
    func thumbnail(choice: MotionChoice, time: CFTimeInterval, width: Int, height: Int) -> MTLTexture? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
        descriptor.usage = [.shaderRead, .shaderWrite]
        descriptor.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: descriptor),
              let buffer = queue.makeCommandBuffer(),
              let encoder = buffer.makeComputeCommandEncoder() else { return nil }
        var uniforms = MotionUniforms(current: choice.clamped(), previous: choice.clamped(), mix: 1, time: Float(time))
        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(texture, index: 0)
        encoder.setBytes(&uniforms, length: MemoryLayout<MotionUniforms>.stride, index: 0)
        let w = pipeline.threadExecutionWidth
        let h = max(1, pipeline.maxTotalThreadsPerThreadgroup / w)
        encoder.dispatchThreads(MTLSize(width: width, height: height, depth: 1), threadsPerThreadgroup: MTLSize(width: w, height: h, depth: 1))
        encoder.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()
        return texture
    }
}

struct MotionUniforms {
    var time: Float
    var speed: Float
    var mix: Float
    var look: Int32
    var previousLook: Int32
    var primary: SIMD4<Float>
    var secondary: SIMD4<Float>
    var previousPrimary: SIMD4<Float>
    var previousSecondary: SIMD4<Float>

    init(current: MotionChoice, previous: MotionChoice, mix: Float, time: Float) {
        self.time = time
        self.speed = Float(current.speed)
        self.mix = mix
        self.look = MotionUniforms.lookID(current.look)
        self.previousLook = MotionUniforms.lookID(previous.look)
        self.primary = MotionUniforms.vector(current.primary)
        self.secondary = MotionUniforms.vector(current.secondary)
        self.previousPrimary = MotionUniforms.vector(previous.primary)
        self.previousSecondary = MotionUniforms.vector(previous.secondary)
    }

    static func lookID(_ name: String) -> Int32 {
        switch name {
        case "bokeh": return 1
        case "rays": return 2
        case "particles": return 3
        case "aurora": return 4
        case "waves": return 5
        case "linen": return 6
        case "embers": return 7
        default: return 0
        }
    }

    static func vector(_ color: RGBAColor) -> SIMD4<Float> {
        SIMD4(Float(color.r), Float(color.g), Float(color.b), Float(color.a))
    }
}

enum MotionRenderError: Error {
    case device
    case shader
}

enum MotionShader {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Uniforms {
        float time;
        float speed;
        float mix;
        int look;
        int previousLook;
        float4 primary;
        float4 secondary;
        float4 previousPrimary;
        float4 previousSecondary;
    };

    float hash(float2 p) {
        return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
    }

    float noise(float2 p) {
        float2 i = floor(p);
        float2 f = fract(p);
        f = f * f * (3.0 - 2.0 * f);
        return mix(mix(hash(i), hash(i + float2(1, 0)), f.x), mix(hash(i + float2(0, 1)), hash(i + float2(1, 1)), f.x), f.y);
    }

    float4 paint(int look, float2 uv, float t, float4 a, float4 b) {
        if (look == 1) {
            float3 color = a.rgb;
            for (int i = 0; i < 8; ++i) {
                float fi = float(i);
                float2 center = float2(hash(float2(fi, 2.0)), hash(float2(fi, 9.0)));
                center += 0.08 * float2(sin(t * 0.3 + fi), cos(t * 0.22 + fi * 1.7));
                float radius = 0.05 + 0.04 * hash(float2(fi, 4.0));
                float glow = smoothstep(radius, 0.0, length(uv - center));
                color = mix(color, b.rgb, glow * 0.55);
            }
            return float4(color, 1.0);
        }
        if (look == 2) {
            float2 p = uv - float2(0.5, 1.05);
            float angle = atan2(p.x, -p.y);
            float shaft = pow(abs(sin(angle * 6.0 + t * 0.15)), 10.0);
            float falloff = smoothstep(1.15, 0.05, length(p));
            return float4(mix(a.rgb, b.rgb, shaft * falloff), 1.0);
        }
        if (look == 3) {
            float3 color = a.rgb;
            for (int i = 0; i < 14; ++i) {
                float fi = float(i);
                float x = hash(float2(fi, 1.3));
                float y = fract(hash(float2(fi, 5.1)) + t * (0.03 + 0.02 * hash(float2(fi, 8.0))));
                float spark = smoothstep(0.012, 0.0, length(uv - float2(x, y)));
                color = mix(color, b.rgb, spark);
            }
            return float4(color, 1.0);
        }
        if (look == 4) {
            float band = 0.5 + 0.5 * sin(uv.x * 5.0 + t * 0.35 + noise(uv * 2.0 + t) * 2.0);
            float height = smoothstep(0.15, 0.85, uv.y);
            return float4(mix(a.rgb, b.rgb, band * height), 1.0);
        }
        if (look == 5) {
            float wave = 0.5 + 0.5 * sin(uv.y * 18.0 + t * 0.8 + sin(uv.x * 4.0 + t * 0.2));
            return float4(mix(a.rgb, b.rgb, wave * 0.65), 1.0);
        }
        if (look == 6) {
            float weave = noise(uv * 40.0) * 0.35 + noise(uv * 8.0 + t * 0.05) * 0.25;
            return float4(mix(a.rgb, b.rgb, weave), 1.0);
        }
        if (look == 7) {
            float glow = noise(float2(uv.x * 3.0, uv.y * 2.0 - t * 0.25));
            glow = smoothstep(0.45, 0.9, glow);
            float lift = smoothstep(1.0, 0.2, uv.y);
            return float4(mix(a.rgb, b.rgb, glow * lift), 1.0);
        }
        float drift = noise(uv * 2.0 + float2(t * 0.08, t * 0.04));
        return float4(mix(a.rgb, b.rgb, uv.y * 0.75 + drift * 0.25), 1.0);
    }

    kernel void motion_background(
        texture2d<float, access::write> outTex [[texture(0)]],
        constant Uniforms &u [[buffer(0)]],
        uint2 gid [[thread_position_in_grid]]
    ) {
        if (gid.x >= outTex.get_width() || gid.y >= outTex.get_height()) return;
        float2 uv = float2(gid) / float2(outTex.get_width(), outTex.get_height());
        float t = u.time * u.speed;
        float4 now = paint(u.look, uv, t, u.primary, u.secondary);
        float4 then = paint(u.previousLook, uv, t, u.previousPrimary, u.previousSecondary);
        float4 color = mix(then, now, saturate(u.mix));
        outTex.write(float4(color.rgb, 1.0), gid);
    }
    """
}

enum MotionBench {
    static func report() -> String {
        guard let device = MTLCreateSystemDefaultDevice() else { return "motion-bench gpu=unavailable" }
        let renderer: MotionRenderer
        do { renderer = try MotionRenderer(device: device) } catch { return "motion-bench shader=failed" }
        guard let queue = device.makeCommandQueue() else { return "motion-bench queue=failed" }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 1920, height: 1080, mipmapped: false)
        descriptor.usage = [.shaderWrite]
        descriptor.storageMode = .private
        guard let texture = device.makeTexture(descriptor: descriptor) else { return "motion-bench texture=failed" }
        var lines: [String] = []
        var gpuSum = 0.0
        var cpuSum = 0.0
        let frames = 30
        let warmup = 5
        for look in MotionLibrary.looks {
            let choice = look.choice()
            var gpu = 0.0
            var wall = 0.0
            for index in 0..<(frames + warmup) {
                let start = CACurrentMediaTime()
                guard let buffer = queue.makeCommandBuffer(), let encoder = buffer.makeComputeCommandEncoder() else { continue }
                _ = renderer.encode(encoder: encoder, texture: texture, choice: choice, time: Double(index) / 30.0)
                encoder.endEncoding()
                buffer.commit()
                buffer.waitUntilCompleted()
                if index < warmup { continue }
                gpu += buffer.gpuEndTime - buffer.gpuStartTime
                wall += CACurrentMediaTime() - start
            }
            let cpu = max(0, wall - gpu)
            gpuSum += gpu
            cpuSum += cpu
            lines.append(String(format: "%@ gpu_ms=%.2f cpu_ms=%.2f", look.id, gpu / Double(frames) * 1000, cpu / Double(frames) * 1000))
        }
        let count = Double(MotionLibrary.looks.count * frames)
        lines.append(String(format: "1080p30 average gpu_ms=%.2f cpu_ms=%.2f frames=%d", gpuSum / count * 1000, cpuSum / count * 1000, Int(count)))
        return lines.joined(separator: "\n")
    }
}
