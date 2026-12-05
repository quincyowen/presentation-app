import Foundation
import Metal
import PresentationCore

struct RenderOutput {
    var id: UUID
    var name: String
    var kind: OutputKind
    var width: Int
    var height: Int
    var fps: Double
    var includeAlpha: Bool
    var alphaMode: AlphaMode
    var layers: [LayerKind]
    var enabled: Bool
    var timingMark: Bool
    var sender: OpaquePointer?
}

struct RenderSnapshot {
    var outputs: [RenderOutput] = []
    var slideLines: [String] = []
    var slideImagePath: String?
    var slideReference: String?
    var slideType: ItemType = .song
    var slideCleared = false
    var lowerCleared = false
    var announcement = ""
    var announcementCleared = true
    var overlay = ""
    var overlayCleared = true
    var message = ""
    var messageCleared = true
    var maskEnabled = false
    var maskInset = 0.0
    var screen = RGBAColor.black
    var background = RGBAColor.black
    var screenCleared = false
    var backgroundCleared = false
    var backgroundMediaPath: String?
    var motion: MotionChoice?
    var logoImagePath: String?
    var logoX: Double = 0.29
    var logoY: Double = 0.25
    var logoScale: Double = 0.42
    var logoOpacity: Double = 1
    var backgroundScale: String = "fill"
    var backgroundLoop: Bool = true
    var backgroundTrimStart: Double = 0
    var backgroundTrimEnd: Double = 0
    var backgroundPosition: Double = 0
    var backgroundTransport: String = "playing"
    var backgroundStill: Bool = false
    var liveCleared = false
    var transitions: [LayerKind: TransitionHook] = [:]
    var styles = StyleLibrary.standard()
    var frame: UInt64 = 0
    var receiver: OpaquePointer?
}

struct OutputTiming {
    var presented: UInt64 = 0
    var dropped: UInt64 = 0
    var gpuMilliseconds: Double = 0
    var lastIntervalMilliseconds: Double = 0
    var senderFrames: UInt64 = 0
    var senderDrops: UInt64 = 0
    var connections: Int = 0
    var restarts: Int = 0
}

struct CompositorStats {
    var fps: Double = 0
    var dropped: UInt64 = 0
    var gpuMilliseconds: Double = 0
    var outputs: [UUID: OutputTiming] = [:]
    var inputFrames: UInt64 = 0
    var inputDrops: UInt64 = 0
    var inputLatencyMilliseconds: Double = 0
    var inputMaxLatencyMilliseconds: Double = 0
    var inputConnected = false
    var inputZeroCopy = false
}

struct Uniforms {
    var kind = (Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0))
    var enabled = (Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0))
    var transition = (Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0), Int32(0))
    var mix = (Float(1), Float(1), Float(1), Float(1), Float(1), Float(1), Float(1), Float(1))
    var screenColor = SIMD4<Float>(0, 0, 0, 1)
    var backgroundColor = SIMD4<Float>(0, 0, 0, 1)
    var backgroundImage: Int32 = 0
    var showMark: Int32 = 0
    var frameIndex: UInt32 = 0
    var width: UInt32 = 0
    var height: UInt32 = 0
    var alphaMode: Int32 = 0
    var includeAlpha: Int32 = 0
    var stride: UInt32 = 0
    var liveFourCC: UInt32 = 0
    var liveStride: UInt32 = 0
    var liveWidth: UInt32 = 0
    var liveHeight: UInt32 = 0
    var maskInset: Float = 0
    var maskEnabled: Int32 = 0
    var pad: Int32 = 0
}

func store8(_ tuple: inout (Int32, Int32, Int32, Int32, Int32, Int32, Int32, Int32), _ values: [Int32]) {
    withUnsafeMutableBytes(of: &tuple) { raw in
        for index in 0..<8 {
            raw.storeBytes(of: index < values.count ? values[index] : 0, toByteOffset: index * 4, as: Int32.self)
        }
    }
}

func store8f(_ tuple: inout (Float, Float, Float, Float, Float, Float, Float, Float), _ values: [Float]) {
    withUnsafeMutableBytes(of: &tuple) { raw in
        for index in 0..<8 {
            raw.storeBytes(of: index < values.count ? values[index] : 1, toByteOffset: index * 4, as: Float.self)
        }
    }
}
