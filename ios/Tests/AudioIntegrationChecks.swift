import AVFoundation
import Foundation

private struct CheckFailure: Error, CustomStringConvertible {
    let description: String

    init(_ description: String) {
        self.description = description
    }
}

@main
struct AudioIntegrationChecks {
    @MainActor
    static func main() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("IchidoAudioChecks-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let source = directory.appendingPathComponent("synthetic-source.wav")
        try writeFixture(at: source)
        let original = try Data(contentsOf: source)
        let first = directory.appendingPathComponent("quiet.m4a")
        let second = directory.appendingPathComponent("loud.m4a")
        let maximum = directory.appendingPathComponent("max.m4a")
        try await PracticeAudio.exportSegment(from: source, start: 1.125, end: 2.375, to: first)
        try await PracticeAudio.exportSegment(from: source, start: 19.625, end: 20.875, to: second)
        try await PracticeAudio.exportSegment(from: source, start: 2, end: 32, to: maximum)
        let firstDuration = try await PracticeAudio.duration(first)
        let secondDuration = try await PracticeAudio.duration(second)
        let maxDuration = try await PracticeAudio.duration(maximum)
        try check(abs(firstDuration - 1.25) < 0.025, "first selection bounded to 1.25 s: \(firstDuration)")
        try check(abs(secondDuration - 1.25) < 0.025, "second selection bounded to 1.25 s: \(secondDuration)")
        try check(abs(maxDuration - 30) < 0.025, "30-second selection bounded: \(maxDuration)")
        let quietRMS = try rms(first)
        let loudRMS = try rms(second)
        try check(quietRMS > 0.015 && loudRMS > quietRMS * 3, "selection starts at the chosen audio: RMS \(quietRMS), \(loudRMS)")

        // Invalid input must not publish an output or overwrite an existing artifact.
        let invalid = directory.appendingPathComponent("invalid.m4a")
        for (start, end) in [(0.0, 30.2), (1.0, 1.1), (4.0, 2.0), (-0.1, 1.0), (33.0, 34.5)] {
            do {
                try await PracticeAudio.exportSegment(from: source, start: start, end: end, to: invalid)
                throw CheckFailure("invalid range succeeded: \(start)–\(end)")
            } catch PracticeAudioError.invalidRange {
                try check(!FileManager.default.fileExists(atPath: invalid.path), "invalid range published output")
            }
        }

        let protected = try Data(contentsOf: first)
        do {
            try await PracticeAudio.exportSegment(from: source, start: 3, end: 3.1, to: first)
            throw CheckFailure("invalid range succeeded with pre-existing destination")
        } catch PracticeAudioError.invalidRange {}
        try check(try Data(contentsOf: first) == protected, "invalid range changed existing destination")

        let store = PracticeStore(directory: directory.appendingPathComponent("storage"))
        let identifier = try store.make(title: "Synthetic excerpt", referenceURL: first)
        guard let reference = store.practices.first(where: { $0.id == identifier })?.reference else {
            throw CheckFailure("Practice has no saved Reference")
        }
        let stored = store.url(for: reference)
        try FileManager.default.removeItem(at: first)
        try check(try Data(contentsOf: stored) == protected, "stored Reference is not the selected excerpt")
        try check(try Data(contentsOf: source) == original, "trim modified source audio")
        print("PASS: trim duration and audio-content isolation; min/max and invalid ranges; Reference ownership; original unchanged")

        let player = PracticeAudio()
        player.preview(source, start: 19.625, end: 20.875)
        for _ in 0..<60 where !player.isPlaying && player.issue == nil {
            try await Task.sleep(for: .milliseconds(25))
        }
        try check(player.isPlaying, "preview failed to start: \(player.issue ?? "no error reported")")
        player.stopPlaying()
        try check(!player.isPlaying, "preview kept playing after stop")
        print("PASS: selected range preview starts and stops in the iOS audio engine")
    }

    static func check(_ assertion: @autoclosure () throws -> Bool, _ message: String) throws {
        if try !assertion() { throw CheckFailure(message) }
    }

    static func writeFixture(at url: URL) throws {
        let sampleRate = 24_000
        let format = AVAudioFormat(standardFormatWithSampleRate: Double(sampleRate), channels: 1)!
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sampleRate))!
        buffer.frameLength = AVAudioFrameCount(sampleRate)
        let channel = buffer.floatChannelData![0]
        for second in 0..<34 {
            let amplitude: Float = second < 17 ? 0.05 : 0.35
            for frame in 0..<sampleRate {
                channel[frame] = amplitude * sin(2 * .pi * 440 * Float(frame) / Float(sampleRate))
            }
            try file.write(from: buffer)
        }
    }

    static func rms(_ url: URL) throws -> Double {
        let file = try AVAudioFile(forReading: url)
        let buffer = AVAudioPCMBuffer(
            pcmFormat: file.processingFormat,
            frameCapacity: AVAudioFrameCount(file.length)
        )!
        try file.read(into: buffer)
        let channel = buffer.floatChannelData![0]
        let energy = (0..<Int(buffer.frameLength)).reduce(0.0) { result, index in
            result + Double(channel[index] * channel[index])
        }
        return sqrt(energy / Double(buffer.frameLength))
    }
}
