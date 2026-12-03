import Foundation

@main @MainActor struct Checks {
    // Notification delivery schedules MainActor tasks, including nested rebuilds.
    static func settle() async throws { try await Task.sleep(nanoseconds: 40_000_000) }

    static func main() async throws {
        let audio = TottiDuplexAudio.shared
        var failures: [String] = []
        var invalidations = 0
        var received = 0
        func reset(notifyOnStart: Bool = false) throws {
            audio.stop()
            failures = []; invalidations = 0; received = 0
            AVAudioSession.sharedInstance().currentRoute = Route()
            AVAudioEngine.startCount = 0
            AVAudioEngine.notifyOnStart = notifyOnStart
            audio.failed = { failures.append($0) }
            audio.inputInvalidated = { invalidations += 1 }
            audio.receive = { received += $0.count }
            try audio.start()
        }
        try reset(notifyOnStart: true)
        try await settle()
        if CommandLine.arguments.contains("--expect-old-loop") {
            precondition(AVAudioEngine.startCount == 3 && !audio.isRunning)
            precondition(failures == ["音声形式の再設定が繰り返されたため停止しました。"])
            print("REPRODUCED: original handler performed 2 rebuilds and stopped on startup notification 3")
            return
        }
        precondition(AVAudioEngine.startCount == 1 && audio.isRunning && failures.isEmpty)
        precondition(invalidations == 0 && received == 0)
        print("PASS startup notifications retain one graph without inventing PCM")

        let graph = AVAudioEngine.current!
        graph.stop()
        precondition(!audio.inputAvailable(now: 1) && invalidations == 1)
        graph.notify()
        try await settle()
        precondition(AVAudioEngine.startCount == 2 && audio.isRunning && failures.isEmpty && invalidations == 1)
        graph.notify()
        try await settle()
        precondition(AVAudioEngine.startCount == 2)
        print("PASS observed stop rebuilds once and obsolete graph cannot restart capture")

        for mutation: (AVAudioEngine) -> Void in [
            { $0.inputNode.format.sampleRate = 48000 },
            { $0.outputNode.format.channelCount = 2 },
            { _ in AVAudioSession.sharedInstance().currentRoute.inputs[0].uid = "replacement" },
            { _ in AVAudioSession.sharedInstance().currentRoute.outputs[0].portType = .speaker },
            { $0.inputNode.isVoiceProcessingBypassed = true }
        ] {
            try reset()
            mutation(AVAudioEngine.current!)
            AVAudioEngine.current!.notify()
            try await settle()
            precondition(AVAudioEngine.startCount == 2 && invalidations == 1)
        }
        print("PASS changed input/output formats, port identity/type and bypass trigger invalidation")

        try reset()
        let node = AVAudioEngine.current!.inputNode
        let pcm = AVAudioPCMBuffer(pcmFormat: node.format, frameCapacity: 64)!
        pcm.frameLength = 64
        node.tap!(pcm, 0)
        try await settle()
        precondition(received == 128)
        AVAudioEngine.current!.notify()
        try await settle()
        precondition(AVAudioEngine.startCount == 2 && invalidations == 1)
        print("PASS first PCM closes startup exception")

        try reset()
        _ = audio.beginPlayback { preconditionFailure("must not report discarded audio as played") }
        AVAudioEngine.current!.notify()
        try await settle()
        precondition(!audio.isRunning && failures == ["読み上げ中に音声形式が変更されました。"])
        print("PASS playback interruption remains explicit")

        try reset()
        for _ in 0..<3 {
            AVAudioEngine.current!.stop()
            AVAudioEngine.current!.notify()
            try await settle()
        }
        precondition(!audio.isRunning && AVAudioEngine.startCount == 3 && failures.count == 1)
        print("PASS genuinely repeated stops still terminate")

        try reset()
        AVAudioEngine.current!.stop()
        precondition(!audio.inputAvailable(now: 4))
        precondition(!audio.inputAvailable(now: 4.5))
        precondition(failures.count == 1 && !audio.isRunning)
        print("PASS stopped engine without notification still times out")

        try reset()
        audio.inputInvalidated = { audio.stop() }
        AVAudioEngine.current!.stop()
        AVAudioEngine.current!.notify()
        try await settle()
        precondition(!audio.isRunning && AVAudioEngine.startCount == 1)
        print("PASS cancellation during invalidation cannot resurrect capture")
    }
}
