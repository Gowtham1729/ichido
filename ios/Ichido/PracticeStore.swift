import Combine
import Foundation

struct Take: Codable, Identifiable, Equatable {
  let id: UUID
  let number: Int
  let file: String
  let partial: Bool
  let created: Date
}

struct Practice: Codable, Identifiable, Equatable {
  let id: UUID
  let title: String
  let reference: String?
  let sample: Bool
  var takes: [Take]
  let created: Date
  fileprivate var nextTakeNumber: Int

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
        practices = state.practices
        pendingAudioDeletion = state.pendingAudioDeletion ?? []
        activeID = state.activeID.flatMap { id in practices.contains { $0.id == id } ? id : nil }
      }
      canWrite = true
      do { try finishPendingDeletions() } catch { issue = error.localizedDescription }
    } catch {
      issue = PracticeStoreError.unavailable.localizedDescription
    }
  }

  func activate(_ id: UUID) throws {
    guard practices.contains(where: { $0.id == id }) else {
      throw PracticeStoreError.missingPractice
    }
    if activeID != id { try commit(practices, activeID: id) }
  }

  @discardableResult
  func make(title: String, referenceURL: URL?, sample: Bool = false) throws -> UUID {
    try requireWritable()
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
      takes: [], created: Date(), nextTakeNumber: 1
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
    guard filename == (filename as NSString).lastPathComponent, !filename.isEmpty,
      filename != ".", filename != ".."
    else {
      return directory.appendingPathComponent("MissingAudio", isDirectory: false)
    }
    return directory.appendingPathComponent(filename, isDirectory: false)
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
    let ext = source.pathExtension
    let name = UUID().uuidString + (ext.isEmpty ? "" : "." + ext)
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
    let referenced = Set(practices.flatMap { practice in
      practice.takes.map(\.file) + (practice.reference.map { [$0] } ?? [])
    })
    for name in pendingAudioDeletion {
      guard !referenced.contains(name),
        UUID(uuidString: (name as NSString).deletingPathExtension) != nil
      else { continue }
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
