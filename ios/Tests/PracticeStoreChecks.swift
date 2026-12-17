import Foundation

@main
struct PracticeStoreChecks {
  @MainActor
  static func main() throws {
    let fm = FileManager.default
    let scratch = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try fm.createDirectory(at: scratch, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: scratch) }
    let audio = scratch.appendingPathComponent("fixture.m4a")
    try Data([1, 2, 3]).write(to: audio)  // Persistence fixture, not playback audio.
    let directory = scratch.appendingPathComponent("store")
    // The same selection helpers drive the actual Practice and History controls.
    let comparison = PracticeStore(directory: scratch.appendingPathComponent("comparison"))
    let line = try comparison.make(title: "A second look", referenceURL: nil)
    for partial in [false, true, false, false, true] {
      try comparison.appendTake(to: line, file: audio, partial: partial)
    }
    let chosen = comparison.practices[0]
    precondition(
      chosen.practiceComparison?.0.number == 3 && chosen.practiceComparison?.1.number == 4)
    precondition(chosen.historyComparison?.0.number == 1 && chosen.historyComparison?.1.number == 4)
    precondition(chosen.takes.count == 5 && chosen.completeTakes.count == 3)
    let store = PracticeStore(directory: directory)
    precondition(store.practices.isEmpty && store.activeID == nil && store.issue == nil)
    let a = try store.make(title: "A", referenceURL: audio)
    let b = try store.make(title: "B", referenceURL: nil)
    try store.activate(a)
    precondition(store.practices.first(where: { $0.id == b }) != nil && store.activeID == a)
    try store.appendTake(to: a, file: audio, partial: false)
    try store.appendTake(to: a, file: audio, partial: true)
    let first = store.practices[0].takes[0]
    try store.deleteTake(first.id, from: a)
    precondition(!fm.fileExists(atPath: store.url(for: first.file).path))
    try store.appendTake(to: a, file: audio, partial: false)
    precondition(store.practices[0].takes.map(\.number) == [2, 3])
    precondition(store.practices[0].takes.map(\.partial) == [true, false])

    let reopen = PracticeStore(directory: directory)
    precondition(reopen.activeID == a && reopen.practices == store.practices)
    let sample = try reopen.make(title: "Sample", referenceURL: audio, sample: true)
    let reopenedSample = try reopen.make(title: "Sample", referenceURL: nil, sample: true)
    precondition(sample == reopenedSample)
    try reopen.deletePractice(sample)
    precondition(reopen.activeID == nil)
    let freshSample = try reopen.make(title: "Sample", referenceURL: audio, sample: true)
    precondition(freshSample != sample)

    // A delete failure (or an app exit after removing metadata) must leave the
    // filename in a durable retry journal, not orphan the user's recording.
    let retryDir = scratch.appendingPathComponent("retry")
    let blocked = PracticeStore(directory: retryDir, unlink: { _ in
      throw CocoaError(.fileWriteNoPermission)
    })
    let doomed = try blocked.make(title: "To delete", referenceURL: audio)
    try blocked.appendTake(to: doomed, file: audio, partial: false)
    let saved = blocked.practices[0]
    let paths = (saved.takes.map(\.file) + [saved.reference!]).map(blocked.url(for:))
    do {
      try blocked.deletePractice(doomed)
      preconditionFailure("Expected erasure failure")
    } catch PracticeStoreError.couldNotDelete {}
    precondition(blocked.practices.isEmpty && paths.allSatisfy { fm.fileExists(atPath: $0.path) })
    let recovered = PracticeStore(directory: retryDir)
    precondition(recovered.issue == nil && recovered.practices.isEmpty)
    precondition(paths.allSatisfy { !fm.fileExists(atPath: $0.path) })
    let activation = PracticeStore(directory: scratch.appendingPathComponent("activation"))
    let firstID = try activation.make(title: "First", referenceURL: nil)
    let secondID = try activation.make(title: "Second", referenceURL: nil)
    let blockedDB = scratch.appendingPathComponent("activation/Library.json")
    try fm.removeItem(at: blockedDB)
    try fm.createDirectory(at: blockedDB, withIntermediateDirectories: false)
    do {
      try activation.activate(firstID)
      preconditionFailure("Expected persistence failure")
    } catch PracticeStoreError.couldNotSave {}
    precondition(activation.activeID == secondID)

    let database = directory.appendingPathComponent("Library.json")
    let corrupt = Data("not JSON".utf8)
    try corrupt.write(to: database)
    let bad = PracticeStore(directory: directory)
    precondition(bad.issue != nil)
    do {
      _ = try bad.make(title: "Replacement", referenceURL: nil)
      preconditionFailure("Overwrote unreadable metadata")
    } catch PracticeStoreError.unavailable {}
    let preserved = try Data(contentsOf: database)
    precondition(preserved == corrupt)
    print(
      "PracticeStore: persistence, selection, numbering, deletion retry, activation failure, sample reset and corruption checks passed"
    )
  }
}
