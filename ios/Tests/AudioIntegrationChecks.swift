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
    try check(
      abs(firstDuration - 1.25) < 0.025, "first selection bounded to 1.25 s: \(firstDuration)")
    try check(
      abs(secondDuration - 1.25) < 0.025, "second selection bounded to 1.25 s: \(secondDuration)")
    try check(abs(maxDuration - 30) < 0.025, "30-second selection bounded: \(maxDuration)")
    let quietRMS = try rms(first)
    let loudRMS = try rms(second)
    try check(
      quietRMS > 0.015 && loudRMS > quietRMS * 3,
      "selection starts at the chosen audio: RMS \(quietRMS), \(loudRMS)")

    // Invalid input must not publish an output or overwrite an existing artifact.
    let invalid = directory.appendingPathComponent("invalid.m4a")
    for (start, end) in [(0.0, 30.2), (1.0, 1.1), (4.0, 2.0), (-0.1, 1.0), (33.0, 34.5)] {
      do {
        try await PracticeAudio.exportSegment(from: source, start: start, end: end, to: invalid)
        throw CheckFailure("invalid range succeeded: \(start)–\(end)")
      } catch PracticeAudioError.invalidRange {
        try check(
          !FileManager.default.fileExists(atPath: invalid.path), "invalid range published output")
      }
    }

    let protected = try Data(contentsOf: first)
    do {
      try await PracticeAudio.exportSegment(from: source, start: 3, end: 3.1, to: first)
      throw CheckFailure("invalid range succeeded with pre-existing destination")
    } catch PracticeAudioError.invalidRange {}
    try check(
      try Data(contentsOf: first) == protected, "invalid range changed existing destination")

    let store = PracticeStore(directory: directory.appendingPathComponent("storage"))
    let identifier = try store.make(title: "Synthetic excerpt", referenceURL: first)
    guard let reference = store.practices.first(where: { $0.id == identifier })?.reference else {
      throw CheckFailure("Practice has no saved Reference")
    }
    let stored = store.url(for: reference)
    try FileManager.default.removeItem(at: first)
    try check(
      try Data(contentsOf: stored) == protected, "stored Reference is not the selected excerpt")
    try check(try Data(contentsOf: source) == original, "trim modified source audio")
    print(
      "PASS: trim duration and audio-content isolation; min/max and invalid ranges; Reference ownership; original unchanged"
    )

    let namedPaths = directory.appendingPathComponent("private-source-folder")
    try FileManager.default.createDirectory(at: namedPaths, withIntermediateDirectories: false)
    let namedSources = ["First meeting.wav", "Second meeting.wav"].map { label in
      namedPaths.appendingPathComponent(label)
    }
    let firstSelection = directory.appendingPathComponent("named-first.m4a")
    let secondSelection = directory.appendingPathComponent("named-second.m4a")
    let selectionFiles = [firstSelection, secondSelection]
    try writeFixture(at: namedSources[0])
    try writeFixture(at: namedSources[1], firstAmplitude: 0.2)
    for (input, output) in zip(namedSources, selectionFiles) {
      try await PracticeAudio.exportSegment(from: input, start: 1.125, end: 2.375, to: output)
    }

    let importedDir = directory.appendingPathComponent("named-practices")
    let imported = PracticeStore(directory: importedDir)
    let namedIDs = try zip(namedSources, selectionFiles).map { pair in
      try imported.makeClip(from: pair.0, excerpt: pair.1, start: 1.125, end: 2.375)
    }
    guard let firstPreview = imported.practice(namedIDs[0]),
      let secondPreview = imported.practice(namedIDs[1]),
      let firstReference = firstPreview.reference, let secondReference = secondPreview.reference
    else { throw CheckFailure("same-range imports did not retain both saved Practices") }
    try check(firstPreview.isByEar && secondPreview.isByEar, "imports are not in by-ear mode")
    try check(
      firstPreview.title == namedSources[0].lastPathComponent
        && secondPreview.title == namedSources[1].lastPathComponent, "clip labels lost their file names")
    try check(
      firstPreview.clipOrigin?.start == secondPreview.clipOrigin?.start
        && firstPreview.clipOrigin?.end == secondPreview.clipOrigin?.end, "fixture ranges differ")
    try check(
      firstPreview.previewAccessibilityLabel != secondPreview.previewAccessibilityLabel
        && firstPreview.previewAccessibilityID != secondPreview.previewAccessibilityID,
      "same-range imports have indistinguishable accessible rows")
    try check(secondPreview.previewAccessibilityLabel.contains(secondPreview.createdLabel),
              "accessible preview has no localized save timestamp")
    let distinctA = try rms(imported.url(for: firstReference))
    let distinctB = try rms(imported.url(for: secondReference))
    try check(distinctB > distinctA * 3, "second named Practice points to the first clip")
    // ContentView uses the same read-only lookup to preview a saved Practice.
    try check(imported.activeID == namedIDs[1], "previewing the first clip changed the active Practice")
    let restarted = PracticeStore(directory: importedDir)
    try check(restarted.practice(namedIDs[0]) == firstPreview && restarted.practice(namedIDs[1]) == secondPreview,
              "clip metadata or preview lookup did not survive relaunch")
    try check(restarted.activeID == namedIDs[1], "active Practice changed across relaunch")
    try restarted.activate(namedIDs[0])
    try check(restarted.activeID == namedIDs[0], "explicitly opening the first Practice did not activate it")
    let storedMetadata = try String(
      contentsOf: importedDir.appendingPathComponent("Library.json"), encoding: .utf8)
    try check(!storedMetadata.contains("private-source-folder"), "saved metadata contains the source path")
    print("PASS: same-range clips have distinct accessible previews, remain independent, and preserve active Practice across relaunch")

    let player = PracticeAudio()
    player.preview(source, start: 19.625, end: 20.875)
    for _ in 0..<60 where !player.isPlaying && player.issue == nil {
      try await Task.sleep(for: .milliseconds(25))
    }
    try check(player.isPlaying, "preview failed to start: \(player.issue ?? "no error reported")")
    try check(player.currentClipName == "selection", "preview lost its name during export")
    try await Task.sleep(for: .milliseconds(260))
    player.toggle()
    let paused = player.position
    try await Task.sleep(for: .milliseconds(180))
    try check(player.phase == .paused && paused > 0 && abs(player.position - paused) < 0.03, "pause drift")
    player.toggle()
    try await Task.sleep(for: .milliseconds(150))
    try check(player.isPlaying && player.position > paused, "resume restarted preview")
    player.play([secondSelection])
    try check(player.playlist == [secondSelection] && player.position < 0.15, "switch failed")
    NotificationCenter.default.post(name: AVAudioSession.routeChangeNotification,
      object: AVAudioSession.sharedInstance(), userInfo: [
        AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue])
    try await Task.sleep(for: .milliseconds(80))
    try check(player.phase == .idle, "output unplug left audio active")
    player.preview(source, start: 0, end: 1)
    try check(player.phase == .loading, "preview never entered loading")
    player.toggle()
    try await Task.sleep(for: .milliseconds(250))
    try check(player.phase == .idle && player.playlist.isEmpty, "cancelled preview resumed")
    player.play([firstSelection, secondSelection])
    NotificationCenter.default.post(name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(), userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
    try await Task.sleep(for: .milliseconds(80))
    try check(player.phase == .idle && player.playlist.isEmpty, "interruption left comparison active")
    try check(!player.isPlaying, "preview kept playing after stop")
    // A pending sample export must not replace a more recent Play request.
    player.preview(source, start: 0, end: 1, name: "sample")
    player.play([firstSelection], names: ["reference"])
    try await Task.sleep(for: .milliseconds(250))
    try check(player.isPlaying && player.currentClipName == "reference" && player.playlist == [firstSelection],
              "pending preview replaced the active reference")
    player.play([invalid])
    try check(player.issue != nil && player.phase == .idle && player.playlist.isEmpty,
              "missing file did not reset playback")
    print("PASS: preview pause, resume, switch, cancellation, route removal, interruption and missing audio")

    // The real playback engine must finish both complete excerpts, not
    // silently stop at the end of the first item in the comparison.
    player.play([firstSelection, secondSelection], names: ["reference", "Take 2"])
    try check(player.currentClipName == "reference", "comparison did not begin with the reference")
    try check(player.isPlaying, "two-clip comparison did not start")
    let start = ContinuousClock.now
    var sawSecond = false
    for _ in 0..<260 where player.isPlaying && player.issue == nil {
      if !sawSecond && player.index == 1 && player.position > 0.1 {
        sawSecond = true
        player.toggle()
        try check(player.currentClipName == "Take 2", "wrong clip announced during comparison")
        let secondPosition = player.position
        try await Task.sleep(for: .milliseconds(120))
        try check(player.phase == .paused && player.index == 1 && abs(player.position - secondPosition) < 0.03,
                  "paused comparison lost its second clip")
        player.toggle()
        try check(player.isPlaying && player.index == 1 && player.position >= secondPosition - 0.03,
                  "comparison restarted the wrong clip")
      }
      try await Task.sleep(for: .milliseconds(20))
    }
    try check(sawSecond && player.currentClipName == nil && player.index == 0 && player.playlist.isEmpty, "queue position did not advance and reset")
    let elapsed = start.duration(to: .now)
    try check(!player.isPlaying && player.issue == nil, "two-clip comparison did not finish")
    try check(elapsed >= .milliseconds(2200), "comparison ended before both clips could play")
    print("PASS: the iOS comparison engine plays both synthetic excerpts before settling")
  }

  static func check(_ assertion: @autoclosure () throws -> Bool, _ message: String) throws {
    if try !assertion() { throw CheckFailure(message) }
  }

  static func writeFixture(at url: URL, firstAmplitude: Float = 0.05) throws {
    let sampleRate = 24_000
    let format = AVAudioFormat(standardFormatWithSampleRate: Double(sampleRate), channels: 1)!
    let file = try AVAudioFile(forWriting: url, settings: format.settings)
    let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sampleRate))!
    buffer.frameLength = AVAudioFrameCount(sampleRate)
    let channel = buffer.floatChannelData![0]
    for second in 0..<34 {
      let amplitude: Float = second < 17 ? firstAmplitude : 0.35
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
