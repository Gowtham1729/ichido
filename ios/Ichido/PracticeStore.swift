import Combine
import Foundation

struct Take: Codable, Identifiable, Equatable {
  let id: UUID
  let number: Int
  let file: String
  let partial: Bool
  let created: Date

  var createdLabel: String { SavedDateLabel.format(created) }
}

private enum SavedDateLabel {
  private static let formatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .medium
    formatter.doesRelativeDateFormatting = true
    return formatter
  }()

  static func format(_ date: Date) -> String { formatter.string(from: date) }
}

enum PracticeMode: String, Codable {
  case written, sample, byEar
}

struct ClipOrigin: Codable, Equatable {
  let filename: String?
  let start: Double
  let end: Double

  var rangeLabel: String {
    let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1...2))
    return "\(start.formatted(format))–\(end.formatted(format)) s"
  }
}

struct Practice: Codable, Identifiable, Equatable {
  let id: UUID
  let title: String
  let reference: String?
  let sample: Bool
  var takes: [Take]
  let created: Date
  fileprivate var nextTakeNumber: Int
  // Optional only for decoding snapshots written before these fields existed.
  fileprivate let mode: PracticeMode?
  let clipOrigin: ClipOrigin?

  var isByEar: Bool {
    if let mode { return mode == .byEar }
    // Old clip imports carried a reference and stored the range in the title.
    return !sample && reference != nil && title.hasPrefix("Practice by ear · ")
  }

  var createdLabel: String { SavedDateLabel.format(created) }
  var libraryDetail: String {
    [clipOrigin?.rangeLabel, createdLabel].compactMap { $0 }.joined(separator: " · ")
  }
  var takeCountLabel: String { "\(takes.count) \(takes.count == 1 ? "Take" : "Takes")" }
  var previewAccessibilityLabel: String { previewAccessibilityLabel(title: title) }
  func previewAccessibilityLabel(title: String) -> String {
    [title, clipOrigin?.rangeLabel, createdLabel, takeCountLabel]
      .compactMap { $0 }.joined(separator: ", ")
  }
  var previewAccessibilityID: String { "preview-" + id.uuidString }

  var completeTakes: [Take] { takes.filter { !$0.partial } }

  /// While rehearsing, compare the last retry with the immediately preceding complete Take.
  var practiceComparison: (Take, Take)? {
    let all = completeTakes
    guard let latest = all.last, let previous = all.dropLast().last else { return nil }
    return (previous, latest)
  }

  /// On return, compare the earliest and newest complete Take, regardless of interrupted attempts.
  var historyComparison: (Take, Take)? {
    let all = completeTakes
    guard let first = all.first, let latest = all.last, first.id != latest.id else { return nil }
    return (first, latest)
  }
}

enum PracticeStoreError: LocalizedError {
  case unavailable, missingPractice, missingTake, emptyTitle, emptyAudio
  case couldNotSave, couldNotDelete

  var errorDescription: String? {
    switch self {
    case .unavailable: "Your saved practices couldn’t be opened. No data was changed."
    case .missingPractice: "This practice is no longer in your library."
    case .missingTake: "This take is no longer in your practice."
    case .emptyTitle: "Give this practice a name."
    case .emptyAudio: "This audio file is empty or unavailable."
    case .couldNotSave: "Couldn’t save this change. Try again or check your free storage."
    case .couldNotDelete: "The audio couldn’t be erased yet. Ichido will retry the next time it opens."
    }
  }
}

@MainActor
final class PracticeStore: ObservableObject {
  @Published private(set) var practices: [Practice] = []
  @Published private(set) var activeID: UUID?
  @Published var issue: String?

  private struct Snapshot: Codable {
    let practices: [Practice]
    let activeID: UUID?
    let pendingAudioDeletion: [String]?
  }

  private let directory: URL
  private let files = FileManager.default
  private let unlink: (URL) throws -> Void
  private var pendingAudioDeletion: [String] = []
  private var canWrite = false
  private var database: URL { directory.appendingPathComponent("Library.json") }

  init(directory override: URL? = nil, unlink: ((URL) throws -> Void)? = nil) {
    self.unlink = unlink ?? { try FileManager.default.removeItem(at: $0) }
    directory =
      override
      ?? URL.applicationSupportDirectory.appendingPathComponent("Ichido", isDirectory: true)
    do {
      try files.createDirectory(at: directory, withIntermediateDirectories: true)
      #if os(iOS)
        var root = directory
        var settings = URLResourceValues()
        settings.isExcludedFromBackup = true
        try root.setResourceValues(settings)
        try files.setAttributes(
          [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
          ofItemAtPath: directory.path)
      #endif
      if files.fileExists(atPath: database.path) {
        let state = try JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: database))
        guard Set(state.practices.map(\.id)).count == state.practices.count,
          state.activeID == nil || state.practices.contains(where: { $0.id == state.activeID }),
          Self.references(in: state.practices).allSatisfy(Self.isLocalFilename)
        else { throw PracticeStoreError.unavailable }
        practices = state.practices
        pendingAudioDeletion = state.pendingAudioDeletion ?? []
        activeID = state.activeID
        canWrite = true
        do { try finishPendingDeletions() } catch { issue = error.localizedDescription }
        try? reconcileUncommittedAudio()
      } else {
        // Record a reliable empty snapshot before the first audio copy. A missing
        // database alongside existing media is not evidence of an empty Library.
        guard try generatedMedia().isEmpty else {
          throw PracticeStoreError.unavailable
        }
        canWrite = true
        try commit([], activeID: nil)
      }
    } catch {
      canWrite = false
      issue = PracticeStoreError.unavailable.localizedDescription
    }
  }

  func practice(_ id: UUID) -> Practice? { practices.first { $0.id == id } }

  func activate(_ id: UUID) throws {
    guard practices.contains(where: { $0.id == id }) else {
      throw PracticeStoreError.missingPractice
    }
    if activeID != id { try commit(practices, activeID: id) }
  }

  @discardableResult
  func make(title: String, referenceURL: URL?, sample: Bool = false) throws -> UUID {
    try make(
      title: title, referenceURL: referenceURL, mode: sample ? .sample : .written, clipOrigin: nil)
  }

  @discardableResult
  func makeClip(from source: URL, excerpt: URL, start: Double, end: Double) throws -> UUID {
    guard start.isFinite, end.isFinite, start >= 0, end > start else {
      throw PracticeStoreError.emptyAudio
    }
    let filename = source.lastPathComponent.components(separatedBy: .controlCharacters)
      .joined().trimmingCharacters(in: .whitespacesAndNewlines)
    let origin = ClipOrigin(filename: filename.isEmpty ? nil : filename, start: start, end: end)
    return try make(
      title: origin.filename ?? "Audio clip", referenceURL: excerpt, mode: .byEar, clipOrigin: origin)
  }

  private func make(
    title: String, referenceURL: URL?, mode: PracticeMode, clipOrigin: ClipOrigin?
  ) throws -> UUID {
    try requireWritable()
    let sample = mode == .sample
    if sample, let existing = practices.first(where: \.sample) {
      if existing.id != activeID { try commit(practices, activeID: existing.id) }
      return existing.id
    }

    let enteredTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !enteredTitle.isEmpty || referenceURL != nil else { throw PracticeStoreError.emptyTitle }
    let title = enteredTitle.isEmpty ? "Audio clip" : enteredTitle

    let copiedFile = try referenceURL.map(copyAudio)
    let practice = Practice(
      id: UUID(), title: title, reference: copiedFile, sample: sample,
      takes: [], created: Date(), nextTakeNumber: 1, mode: mode, clipOrigin: clipOrigin
    )
    do { try commit(practices + [practice], activeID: practice.id) } catch {
      if let copiedFile { try? files.removeItem(at: url(for: copiedFile)) }
      throw error
    }
    return practice.id
  }

  func appendTake(to id: UUID, file: URL, partial: Bool) throws {
    try requireWritable()
    var updated = practices
    guard let index = updated.firstIndex(where: { $0.id == id }) else {
      throw PracticeStoreError.missingPractice
    }
    let number = updated[index].nextTakeNumber
    let copiedFile = try copyAudio(file)
    updated[index].takes.append(
      Take(id: UUID(), number: number, file: copiedFile, partial: partial, created: Date()))
    updated[index].nextTakeNumber += 1
    do { try commit(updated, activeID: activeID) } catch {
      try? files.removeItem(at: url(for: copiedFile))
      throw error
    }
  }

  func deleteTake(_ take: UUID, from id: UUID) throws {
    try requireWritable()
    var updated = practices
    guard let index = updated.firstIndex(where: { $0.id == id }) else {
      throw PracticeStoreError.missingPractice
    }
    guard let takeIndex = updated[index].takes.firstIndex(where: { $0.id == take }) else {
      throw PracticeStoreError.missingTake
    }
    let audio = updated[index].takes.remove(at: takeIndex).file
    try commit(updated, activeID: activeID, deleting: [audio])
    try finishPendingDeletions()
  }

  func deletePractice(_ id: UUID) throws {
    try requireWritable()
    var updated = practices
    guard let index = updated.firstIndex(where: { $0.id == id }) else {
      throw PracticeStoreError.missingPractice
    }
    let removed = updated.remove(at: index)
    let audio = removed.takes.map(\.file) + (removed.reference.map { [$0] } ?? [])
    try commit(updated, activeID: activeID == id ? nil : activeID, deleting: audio)
    try finishPendingDeletions()
  }

  func url(for filename: String) -> URL {
    directory.appendingPathComponent(
      Self.isLocalFilename(filename) ? filename : "MissingAudio", isDirectory: false)
  }

  private nonisolated static func isLocalFilename(_ name: String) -> Bool {
    name == (name as NSString).lastPathComponent && !name.isEmpty && name != "." && name != ".."
  }

  private static let mediaPrefix = "IchidoAudio-"
  private static let mediaExtensions: Set<String> = ["m4a", "caf"]

  private static func isGeneratedMedia(_ name: String) -> Bool {
    guard isLocalFilename(name),
      mediaExtensions.contains((name as NSString).pathExtension.lowercased())
    else { return false }
    let stem = (name as NSString).deletingPathExtension
    let identifier = stem.hasPrefix(mediaPrefix) ? String(stem.dropFirst(mediaPrefix.count)) : stem
    // The previous store used unprefixed UUIDs with these same audio extensions.
    return UUID(uuidString: identifier) != nil
  }

  private static func references(in practices: [Practice]) -> Set<String> {
    Set(practices.flatMap { practice in
      practice.takes.map(\.file) + (practice.reference.map { [$0] } ?? [])
    })
  }

  private func generatedMedia() throws -> [URL] {
    try files.contentsOfDirectory(
      at: directory, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey]
    ).filter { file in
      guard Self.isGeneratedMedia(file.lastPathComponent),
        let properties = try? file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
      else { return false }
      return properties.isRegularFile == true && properties.isSymbolicLink == false
    }
  }

  private func reconcileUncommittedAudio() throws {
    let retained = Self.references(in: practices).union(pendingAudioDeletion)
    for file in try generatedMedia() where !retained.contains(file.lastPathComponent) {
      // Retry naturally on the next valid launch if the file cannot be removed yet.
      try? unlink(file)
    }
  }

  private func requireWritable() throws {
    guard canWrite else { throw PracticeStoreError.unavailable }
  }

  private func copyAudio(_ source: URL) throws -> String {
    guard let size = try? source.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
      size.isRegularFile == true, let count = size.fileSize, count > 0
    else {
      throw PracticeStoreError.emptyAudio
    }
    let ext = source.pathExtension.lowercased()
    guard Self.mediaExtensions.contains(ext) else { throw PracticeStoreError.emptyAudio }
    let name = Self.mediaPrefix + UUID().uuidString + "." + ext
    do {
      let destination = url(for: name)
      try files.copyItem(at: source, to: destination)
      #if os(iOS)
        try files.setAttributes(
          [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
          ofItemAtPath: destination.path)
      #endif
      return name
    } catch {
      try? files.removeItem(at: url(for: name))
      throw PracticeStoreError.couldNotSave
    }
  }

  /// Keep filenames until the protected files are gone. If the app exits or an unlink
  /// fails, the next launch can finish without restoring the deleted library rows.
  private func finishPendingDeletions() throws {
    guard !pendingAudioDeletion.isEmpty else { return }
    var remaining: [String] = []
    let referenced = Self.references(in: practices)
    for name in pendingAudioDeletion {
      guard !referenced.contains(name), Self.isGeneratedMedia(name) else { continue }
      do {
        try unlink(url(for: name))
      } catch {
        let failure = error as NSError
        if failure.domain != NSCocoaErrorDomain
          || ![NSFileNoSuchFileError, NSFileReadNoSuchFileError].contains(failure.code) {
          remaining.append(name)
        }
      }
    }
    if remaining != pendingAudioDeletion {
      // A failed journal write leaves already removed paths in the old journal.
      // The next retry sees them as absent and can clear them safely.
      try? commit(practices, activeID: activeID, replacingDeletionJournal: remaining)
    }
    if !remaining.isEmpty { throw PracticeStoreError.couldNotDelete }
  }

  private func commit(
    _ updated: [Practice], activeID: UUID?, deleting: [String] = [],
    replacingDeletionJournal: [String]? = nil
  ) throws {
    try requireWritable()
    let journal = replacingDeletionJournal ?? (pendingAudioDeletion + deleting)
    do {
      let data = try JSONEncoder().encode(
        Snapshot(practices: updated, activeID: activeID, pendingAudioDeletion: journal))
      #if os(iOS)
        try data.write(
          to: database, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
      #else
        try data.write(to: database, options: .atomic)
      #endif
    } catch {
      throw PracticeStoreError.couldNotSave
    }
    practices = updated
    self.activeID = activeID
    pendingAudioDeletion = journal
  }
}
