import AVFoundation
import Combine
import Foundation
import UIKit

enum PracticeAudioError: LocalizedError {
  case unsupported, invalidRange, recordingUnavailable, sampleUnavailable

  var errorDescription: String? {
    switch self {
    case .unsupported: "This file doesn’t contain playable audio. Try another clip."
    case .invalidRange: "Choose between 0.25 and 30 seconds of audio."
    case .recordingUnavailable: "Couldn’t start recording. Check your microphone and try again."
    case .sampleUnavailable: "Couldn’t open the sample. You can still use your own clip."
    }
  }
}

@MainActor
final class PracticeAudio: NSObject, ObservableObject, AVAudioPlayerDelegate,
  AVAudioRecorderDelegate
{
  static let maximumDuration: TimeInterval = 30
  static let minimumDuration: TimeInterval = 0.25

  enum Phase { case idle, loading, playing, paused }
  @Published private(set) var phase: Phase = .idle
  private(set) var playlist: [URL] = []
  private(set) var index = 0
  private var names: [String] = []
  var currentClipName: String? {
    guard phase == .playing || phase == .paused, names.indices.contains(index) else { return nil }
    return names[index]
  }
  var isPlaying: Bool { phase == .playing }
  var position: Double { player?.currentTime ?? 0 }
  var length: Double { player?.duration ?? 0 }

  func toggle() {
    switch phase {
    case .idle: break
    case .loading: stopPlaying()
    case .playing:
      guard let player, player.isPlaying else { return }
      player.pause()
      phase = .paused
      announce("Paused")
    case .paused:
      guard player?.play() == true else {
        stopPlaying()
        issue = "Couldn’t resume playback. Try again."
        return
      }
      phase = .playing
      announce("Resumed")
    }
  }

  private func announce(_ message: String) {
    guard UIAccessibility.isVoiceOverRunning else { return }
    UIAccessibility.post(notification: .announcement, argument: message)
  }
  @Published private(set) var recording = false
  @Published var issue: String?
  var didInterrupt: (() -> Void)?
  var didReachLimit: (() -> Void)?

  var microphoneName: String {
    AVAudioSession.sharedInstance().currentRoute.inputs.first?.portName ?? "System microphone"
  }

  private var player: AVAudioPlayer?
  private var queue: [URL] = []
  private var recorder: AVAudioRecorder?
  private var recordingInputs: [String] = []
  private var previewFile: URL?
  private var previewTask: Task<Void, Never>?

  override init() {
    super.init()
    _ = Self.cleanStagingAtLaunch
    let center = NotificationCenter.default
    let session = AVAudioSession.sharedInstance()
    center.addObserver(
      self, selector: #selector(interruption), name: AVAudioSession.interruptionNotification,
      object: session)
    center.addObserver(
      self, selector: #selector(routeChanged), name: AVAudioSession.routeChangeNotification,
      object: session)
    center.addObserver(
      self, selector: #selector(mediaReset),
      name: AVAudioSession.mediaServicesWereResetNotification, object: session)
  }

  private static var stagingDirectory: URL {
    URL.temporaryDirectory.appending(path: "IchidoAudioStaging", directoryHint: .isDirectory)
  }

  private static let cleanStagingAtLaunch: Void = {
    // Unsaved Takes are session-scoped. Never clean unrelated system temp files.
    let staged = (try? FileManager.default.contentsOfDirectory(
      at: PracticeAudio.stagingDirectory, includingPropertiesForKeys: nil)) ?? []
    for file in staged { try? FileManager.default.removeItem(at: file) }
  }()

  static func stagingFile(extension pathExtension: String) throws -> URL {
    try FileManager.default.createDirectory(
      at: stagingDirectory, withIntermediateDirectories: true,
      attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
    return stagingDirectory.appending(path: UUID().uuidString).appendingPathExtension(pathExtension)
  }

  func requestMic() async -> Bool {
    await AVAudioApplication.requestRecordPermission()
  }

  func beginRecording(to url: URL) throws {
    guard recorder == nil else { throw PracticeAudioError.recordingUnavailable }
    stopPlaying()
    issue = nil
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(
        .playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
      try session.setActive(true)
      let next = try AVAudioRecorder(
        url: url,
        settings: [
          AVFormatIDKey: kAudioFormatMPEG4AAC,
          AVSampleRateKey: 44_100,
          AVNumberOfChannelsKey: 1,
          AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ])
      next.delegate = self
      guard next.record(forDuration: Self.maximumDuration) else {
        throw PracticeAudioError.recordingUnavailable
      }
      recordingInputs = session.currentRoute.inputs.map(\.uid)
      recorder = next
      recording = true
    } catch {
      deactivate()
      try? FileManager.default.removeItem(at: url)
      throw PracticeAudioError.recordingUnavailable
    }
  }

  @discardableResult
  func finishRecording() -> URL? {
    guard let previous = recorder else { return nil }
    recorder = nil
    recordingInputs = []
    recording = false
    previous.delegate = nil
    previous.stop()
    deactivate()
    return previous.url
  }

  private func onRecordingEnded(identity: ObjectIdentifier, successfully: Bool) async {
    guard let active = recorder, ObjectIdentifier(active) == identity else { return }
    // An involuntary stop must not become a complete Take even if AVFoundation
    // could close the file cleanly. Only the configured cap is a normal stop
    // from the delegate; tapping Stop goes directly through finishRecording().
    let length = successfully ? try? await Self.duration(active.url) : nil
    guard let current = recorder, ObjectIdentifier(current) == identity else { return }
    if let length, length >= Self.maximumDuration - 0.25, let didReachLimit {
      didReachLimit()
    } else {
      signalInterruption()
    }
  }

  private func signalInterruption() {
    guard recorder != nil else { return }
    if let didInterrupt {
      didInterrupt()
    } else {
      finishRecording()
    }
  }

  nonisolated func audioRecorderDidFinishRecording(
    _ recorder: AVAudioRecorder, successfully flag: Bool
  ) {
    let identity = ObjectIdentifier(recorder)
    Task { @MainActor [weak self] in
      await self?.onRecordingEnded(identity: identity, successfully: flag)
    }
  }

  nonisolated func audioRecorderEncodeErrorDidOccur(
    _ recorder: AVAudioRecorder, error: (any Error)?
  ) {
    let identity = ObjectIdentifier(recorder)
    Task { @MainActor [weak self] in
      guard let self, let active = self.recorder, ObjectIdentifier(active) == identity else {
        return
      }
      self.signalInterruption()
    }
  }

  func play(_ urls: [URL], names: [String] = []) {
    guard !recording, !urls.isEmpty else { return }
    stopPlaying()
    issue = nil
    playlist = urls
    self.names = names
    phase = .loading
    queue = urls
    startNextPlayback()
  }

  func stopPlaying() {
    previewTask?.cancel()
    previewTask = nil
    let wasPlaying = player != nil
    player?.delegate = nil
    player?.stop()
    player = nil
    queue.removeAll()
    playlist = []
    names = []
    index = 0
    phase = .idle
    if let previewFile {
      try? FileManager.default.removeItem(at: previewFile)
      self.previewFile = nil
    }
    if wasPlaying { deactivate() }
  }

  private func startNextPlayback() {
    guard !queue.isEmpty else {
      announce("Playback complete")
      stopPlaying()
      return
    }
    do {
      let session = AVAudioSession.sharedInstance()
      try session.setCategory(.playback, mode: .spokenAudio)
      try session.setActive(true)
      let next = try AVAudioPlayer(contentsOf: queue.removeFirst())
      next.delegate = self
      guard next.play() else { throw PracticeAudioError.unsupported }
      player = next
      index = max(0, playlist.count - queue.count - 1)
      phase = .playing
      if let currentClipName { announce("Playing " + currentClipName) }
    } catch {
      stopPlaying()
      deactivate()
      issue = "Couldn’t play this audio. Try again."
    }
  }

  nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    let identity = ObjectIdentifier(player)
    Task { @MainActor [weak self] in
      guard let self, let active = self.player, ObjectIdentifier(active) == identity else { return }
      if flag {
        self.startNextPlayback()
      } else {
        self.stopPlaying()
        self.issue = "Playback stopped. Try again."
      }
    }
  }

  nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {
    audioPlayerDidFinishPlaying(player, successfully: false)
  }

  @objc private nonisolated func interruption(_ notification: Notification) {
    guard
      notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
        == AVAudioSession.InterruptionType.began.rawValue
    else { return }
    Task { @MainActor [weak self] in
      self?.stopPlaying()
      self?.signalInterruption()
    }
  }

  @objc private nonisolated func routeChanged(_ notification: Notification) {
    guard let code = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
      let reason = AVAudioSession.RouteChangeReason(rawValue: code),
      [.oldDeviceUnavailable, .newDeviceAvailable, .noSuitableRouteForCategory,
       .routeConfigurationChange].contains(reason)
    else { return }
    let outputRemoved = reason == .oldDeviceUnavailable || reason == .noSuitableRouteForCategory
    Task { @MainActor [weak self] in
      guard let self else { return }
      // Do not continue through the speaker after headphones are removed.
      if outputRemoved { self.stopPlaying() }
      guard self.recording else { return }
      let currentInputs = AVAudioSession.sharedInstance().currentRoute.inputs.map(\.uid)
      if currentInputs != self.recordingInputs { self.signalInterruption() }
    }
  }

  @objc private nonisolated func mediaReset(_ notification: Notification) {
    Task { @MainActor [weak self] in
      self?.stopPlaying()
      self?.signalInterruption()
    }
  }

  private func deactivate() {
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  static func duration(_ url: URL) async throws -> Double {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    guard url.isFileURL else { throw PracticeAudioError.unsupported }
    let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    let tracks = try await asset.loadTracks(withMediaType: .audio)
    let duration = try await asset.load(.duration).seconds
    guard !tracks.isEmpty, duration.isFinite, duration > 0 else {
      throw PracticeAudioError.unsupported
    }
    return duration
  }

  static func exportSegment(from url: URL, start: Double, end: Double, to destination: URL)
    async throws
  {
    guard url.isFileURL, destination.isFileURL,
      url.standardizedFileURL != destination.standardizedFileURL
    else {
      throw PracticeAudioError.unsupported
    }
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    let tracks = try await asset.loadTracks(withMediaType: .audio)
    let duration = try await asset.load(.duration).seconds
    guard !tracks.isEmpty, duration.isFinite, duration > 0 else {
      throw PracticeAudioError.unsupported
    }
    let clippedEnd = min(end, duration)
    let length = clippedEnd - start
    guard start.isFinite, end.isFinite, start >= 0, end <= duration + 0.001,
      length >= minimumDuration - 0.0001, length <= maximumDuration + 0.0001
    else {
      throw PracticeAudioError.invalidRange
    }
    guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A)
    else {
      throw PracticeAudioError.unsupported
    }
    exporter.timeRange = CMTimeRange(
      start: CMTime(seconds: start, preferredTimescale: 44_100),
      duration: CMTime(seconds: length, preferredTimescale: 44_100)
    )
    let scratch = destination.deletingLastPathComponent().appending(path: UUID().uuidString)
      .appendingPathExtension("m4a")
    defer { try? FileManager.default.removeItem(at: scratch) }
    if #available(iOS 18, *) {
      try await exporter.export(to: scratch, as: .m4a)
    } else {
      exporter.outputURL = scratch
      exporter.outputFileType = .m4a
      await exporter.export()
      guard exporter.status == .completed else {
        throw exporter.error ?? PracticeAudioError.unsupported
      }
    }
    try Task.checkCancellation()
    try FileManager.default.moveItem(at: scratch, to: destination)
  }

  func preview(_ url: URL, start: Double, end: Double, name: String = "selection") {
    guard !recording else { return }
    stopPlaying()
    issue = nil
    guard let destination = try? Self.stagingFile(extension: "m4a") else {
      issue = "Couldn’t prepare this selection for playback."
      return
    }
    names = [name]
    phase = .loading
    previewTask = Task { [weak self] in
      var ownsFile = true
      defer { if ownsFile { try? FileManager.default.removeItem(at: destination) } }
      do {
        try await Self.exportSegment(from: url, start: start, end: end, to: destination)
        try Task.checkCancellation()
        guard let self else { return }
        self.previewTask = nil
        self.previewFile = destination
        ownsFile = false
        self.queue = [destination]
        self.startNextPlayback()
      } catch {
        guard !Task.isCancelled, let self else { return }
        self.previewTask = nil
        self.stopPlaying()
        self.issue = "Couldn’t preview this selection. Adjust the range or try another clip."
      }
    }
  }

  func prepareSample(to url: URL) async throws {
    try Task.checkCancellation()
    if FileManager.default.fileExists(atPath: url.path) { return }
    guard let source = Bundle.main.url(forResource: "Sample-Friday", withExtension: "caf") else {
      throw PracticeAudioError.sampleUnavailable
    }
    try FileManager.default.copyItem(at: source, to: url)
  }
}
