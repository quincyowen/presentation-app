import Foundation
import Metal

enum MetalLibrary {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Uniforms {
        int kind[8];
        int enabled[8];
        int transition[8];
        float mix[8];
        float4 screenColor;
        float4 backgroundColor;
        int backgroundImage;
        int showMark;
        uint frameIndex;
        uint width;
        uint height;
        int alphaMode;
        int includeAlpha;
        uint stride;
        uint liveFourCC;
        uint liveStride;
        uint liveWidth;
        uint liveHeight;
        float maskInset;
        int maskEnabled;
    };

    static float4 scaled(texture2d<float, access::read> tex, uint2 gid, uint width, uint height) {
        uint tw = tex.get_width();
        uint th = tex.get_height();
        if (tw == 0 || th == 0 || width == 0 || height == 0) return float4(0.0);
        uint x = min(gid.x * tw / width, tw - 1);
        uint y = min(gid.y * th / height, th - 1);
        return tex.read(uint2(x, y));
    }

    static float4 blend(float4 dst, float4 src) {
        return float4(src.rgb + dst.rgb * (1.0 - src.a), src.a + dst.a * (1.0 - src.a));
    }

    static float4 pick(float4 current, float4 previous, int transition, float mix, uint x, uint width) {
        if (transition == 1) {
            return current * mix + previous * (1.0 - mix);
        }
        if (transition == 2) {
            float edge = float(x) / max(float(width), 1.0);
            return edge < mix ? current : previous;
        }
        return current;
    }

    kernel void composite(
        texture2d<float, access::read> backgroundImage [[texture(0)]],
        texture2d<float, access::read> liveInput [[texture(1)]],
        texture2d<float, access::read> slideCur [[texture(2)]],
        texture2d<float, access::read> slidePrev [[texture(3)]],
        texture2d<float, access::read> announceCur [[texture(4)]],
        texture2d<float, access::read> announcePrev [[texture(5)]],
        texture2d<float, access::read> overlayCur [[texture(6)]],
        texture2d<float, access::read> overlayPrev [[texture(7)]],
        texture2d<float, access::read> lowerCur [[texture(8)]],
        texture2d<float, access::read> lowerPrev [[texture(9)]],
        texture2d<float, access::read> messageCur [[texture(10)]],
        texture2d<float, access::read> messagePrev [[texture(11)]],
        texture2d<float, access::write> outTex [[texture(12)]],
        constant Uniforms &u [[buffer(0)]],
        uint2 gid [[thread_position_in_grid]]
    ) {
        if (gid.x >= u.width || gid.y >= u.height) return;
        float4 dst = float4(0.0);
        for (int i = 0; i < 8; ++i) {
            if (u.enabled[i] == 0) continue;
            int kind = u.kind[i];
            float4 src = float4(0.0);
            if (kind == 0) src = u.screenColor;
            else if (kind == 1) src = u.backgroundImage != 0 ? scaled(backgroundImage, gid, u.width, u.height) : u.backgroundColor;
            else if (kind == 2) src = scaled(liveInput, gid, u.width, u.height);
            else if (kind == 3) src = pick(scaled(slideCur, gid, u.width, u.height), scaled(slidePrev, gid, u.width, u.height), u.transition[i], u.mix[i], gid.x, u.width);
            else if (kind == 4) src = pick(scaled(announceCur, gid, u.width, u.height), scaled(announcePrev, gid, u.width, u.height), u.transition[i], u.mix[i], gid.x, u.width);
            else if (kind == 5) src = pick(scaled(overlayCur, gid, u.width, u.height), scaled(overlayPrev, gid, u.width, u.height), u.transition[i], u.mix[i], gid.x, u.width);
            else if (kind == 6) src = pick(scaled(lowerCur, gid, u.width, u.height), scaled(lowerPrev, gid, u.width, u.height), u.transition[i], u.mix[i], gid.x, u.width);
            else if (kind == 7) src = pick(scaled(messageCur, gid, u.width, u.height), scaled(messagePrev, gid, u.width, u.height), u.transition[i], u.mix[i], gid.x, u.width);
            dst = blend(dst, src);
        }
        if (u.maskEnabled != 0) {
            float2 uv = float2(gid) / float2(max(u.width, 1u), max(u.height, 1u));
            float inset = clamp(u.maskInset, 0.0, 0.45);
            float inside = 1.0;
            if (uv.x < inset || uv.y < inset || uv.x > 1.0 - inset || uv.y > 1.0 - inset) inside = 0.0;
            dst.rgb *= inside;
            dst.a *= inside;
        }
        if (u.showMark != 0) {
            uint mark = (u.frameIndex * 8u) % max(u.width, 1u);
            if (gid.y >= u.height - 6 && gid.x >= mark && gid.x < mark + 10) {
                dst = float4(1.0, 1.0, 1.0, 1.0);
            }
        }
        outTex.write(dst, gid);
    }

    static float3 encodeRGB(float4 pixel, int alphaMode) {
        if (pixel.a <= 0.001) return float3(0.0);
        if (alphaMode == 1) return pixel.rgb;
        return pixel.rgb / pixel.a;
    }

    static uchar quant(float v) {
        return uchar(clamp(round(v * 255.0), 0.0, 255.0));
    }

    kernel void bgra_to_yuv(
        texture2d<float, access::read> source [[texture(0)]],
        device uchar *dst [[buffer(0)]],
        constant Uniforms &u [[buffer(1)]],
        uint2 gid [[thread_position_in_grid]]
    ) {
        if ((gid.x * 2u) >= u.width || gid.y >= u.height) return;
        uint2 p0 = uint2(gid.x * 2u, gid.y);
        uint2 p1 = uint2(min(gid.x * 2u + 1u, u.width - 1u), gid.y);
        float4 a = source.read(p0);
        float4 b = source.read(p1);
        float3 c0 = encodeRGB(a, u.alphaMode);
        float3 c1 = encodeRGB(b, u.alphaMode);
        float y0 = dot(c0, float3(0.2126, 0.7152, 0.0722));
        float y1 = dot(c1, float3(0.2126, 0.7152, 0.0722));
        float cb = dot(c0, float3(-0.114572, -0.385428, 0.5)) + 0.5;
        float cr = dot(c0, float3(0.5, -0.454153, -0.045847)) + 0.5;
        uint base = gid.y * u.stride + gid.x * 4u;
        dst[base] = quant(cb);
        dst[base + 1] = quant(y0);
        dst[base + 2] = quant(cr);
        dst[base + 3] = quant(y1);
        if (u.includeAlpha != 0) {
            uint alphaBase = u.stride * u.height;
            dst[alphaBase + gid.y * u.width + p0.x] = quant(a.a);
            if (p1.x != p0.x) dst[alphaBase + gid.y * u.width + p1.x] = quant(b.a);
        }
    }

    kernel void upload_live(
        device const uchar *src [[buffer(0)]],
        texture2d<float, access::write> dst [[texture(0)]],
        constant Uniforms &u [[buffer(1)]],
        uint2 gid [[thread_position_in_grid]]
    ) {
        if (gid.x >= u.width || gid.y >= u.height || u.liveWidth == 0 || u.liveHeight == 0) return;
        uint sx = min(gid.x * u.liveWidth / u.width, u.liveWidth - 1);
        uint sy = min(gid.y * u.liveHeight / u.height, u.liveHeight - 1);
        float4 color = float4(0.0, 0.0, 0.0, 1.0);
        if (u.liveFourCC == 0x41524742u || u.liveFourCC == 0x41584247u) {
            uint row = u.liveStride == 0 ? u.liveWidth * 4u : u.liveStride;
            uint i = sy * row + sx * 4u;
            color = float4(float(src[i + 2]) / 255.0, float(src[i + 1]) / 255.0, float(src[i]) / 255.0, float(src[i + 3]) / 255.0);
        } else {
            uint row = u.liveStride == 0 ? u.liveWidth * 2u : u.liveStride;
            uint pair = sx / 2u;
            uint i = sy * row + pair * 4u;
            float cb = float(src[i]) / 255.0 - 0.5;
            float y0 = float(src[i + 1]) / 255.0;
            float cr = float(src[i + 2]) / 255.0 - 0.5;
            float y1 = float(src[i + 3]) / 255.0;
            float y = (sx & 1u) != 0u ? y1 : y0;
            float r = y + 1.5748 * cr;
            float g = y - 0.187324 * cb - 0.468124 * cr;
            float b = y + 1.8556 * cb;
            float a = 1.0;
            if (u.liveFourCC == 0x41565955u) {
                uint alphaBase = row * u.liveHeight;
                a = float(src[alphaBase + sy * u.liveWidth + sx]) / 255.0;
            }
            color = float4(saturate(float3(r, g, b)) * a, a);
        }
        dst.write(color, gid);
    }
    """

    static func makeLibrary(device: MTLDevice) throws -> MTLLibrary {
        let options = MTLCompileOptions()
        options.languageVersion = .version3_0
        do {
            return try device.makeLibrary(source: source, options: options)
        } catch {
            throw error
        }
    }
}
