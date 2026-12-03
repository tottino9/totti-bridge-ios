// Test-only stand-ins for graph state and callbacks. No audio hardware or acoustic model.
import Foundation

typealias AVAudioFrameCount = UInt32
enum PCMFormat { case pcmFormatInt16 }
enum ConversionStatus { case error, haveData }
enum SupplyStatus { case noDataNow, haveData }
enum CompletionType { case dataPlayedBack }
extension Notification.Name {
    static let AVAudioEngineConfigurationChange = Self("test.audio.graph.configuration")
}

struct AVAudioFormat: Equatable {
    var sampleRate: Double
    var channelCount: UInt32
    init?(standardFormatWithSampleRate rate: Double, channels: UInt32) {
        sampleRate = rate
        channelCount = channels
    }
    init?(commonFormat: PCMFormat, sampleRate: Double, channels: UInt32, interleaved: Bool) {
        self.init(standardFormatWithSampleRate: sampleRate, channels: channels)
    }
}

final class AVAudioPCMBuffer {
    let format: AVAudioFormat
    var frameLength: AVAudioFrameCount = 0
    let int16ChannelData: [UnsafeMutablePointer<Int16>]?
    init?(pcmFormat: AVAudioFormat, frameCapacity: AVAudioFrameCount) {
        format = pcmFormat
        let samples = UnsafeMutablePointer<Int16>.allocate(capacity: Int(frameCapacity))
        samples.initialize(repeating: 0, count: Int(frameCapacity))
        int16ChannelData = [samples]
    }
    deinit { int16ChannelData?.first?.deallocate() }
}

struct AVAudioConverter {
    init?(from: AVAudioFormat, to: AVAudioFormat) {}
    func convert(to buffer: AVAudioPCMBuffer, error: inout NSError?,
                 withInputFrom supply: (UInt32, UnsafeMutablePointer<SupplyStatus>) -> AVAudioPCMBuffer?) -> ConversionStatus {
        var status = SupplyStatus.noDataNow
        buffer.frameLength = supply(1, &status)?.frameLength ?? 0
        return .haveData
    }
}

enum PortType { case bluetoothHFP, speaker }
struct Port { var uid: String; var portType: PortType }
struct Route {
    var inputs = [Port(uid: "test-mic", portType: .bluetoothHFP)]
    var outputs = [Port(uid: "test-output", portType: .bluetoothHFP)]
}
final class AVAudioSession {
    static let instance = AVAudioSession()
    static func sharedInstance() -> AVAudioSession { instance }
    var currentRoute = Route()
}

final class AudioNode {
    var format = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!
    var isVoiceProcessingEnabled = false
    var isVoiceProcessingBypassed = false
    var tap: ((AVAudioPCMBuffer, Int) -> Void)?
    func setVoiceProcessingEnabled(_ value: Bool) throws { isVoiceProcessingEnabled = value }
    func outputFormat(forBus: Int) -> AVAudioFormat { format }
    func installTap(onBus: Int, bufferSize: Int, format: AVAudioFormat, block: @escaping (AVAudioPCMBuffer, Int) -> Void) {
        tap = block
    }
    func removeTap(onBus: Int) { tap = nil }
}
final class AVAudioPlayerNode {
    var isPlaying = false
    func play() { isPlaying = true }
    func stop() { isPlaying = false }
    func scheduleBuffer(_ buffer: AVAudioPCMBuffer, completionCallbackType: CompletionType,
                        completionHandler: @escaping (CompletionType) -> Void) {}
}

final class AVAudioEngine: NSObject {
    static var current: AVAudioEngine?
    static var startCount = 0
    static var notifyOnStart = false
    var isRunning = false
    let inputNode = AudioNode()
    let outputNode = AudioNode()
    let mainMixerNode = AudioNode()
    func attach(_ player: AVAudioPlayerNode) {}
    func connect(_ player: AVAudioPlayerNode, to: AudioNode, format: AVAudioFormat) {}
    func prepare() {}
    func start() throws {
        Self.current = self
        Self.startCount += 1
        isRunning = true
        if Self.notifyOnStart { notify() }
    }
    func notify() { NotificationCenter.default.post(name: .AVAudioEngineConfigurationChange, object: self) }
    func stop() { isRunning = false }
}
