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

    // Existing snapshots decode without requiring the new mode or clip metadata.
    let legacyDir = scratch.appendingPathComponent("legacy")
    let legacyStore = PracticeStore(directory: legacyDir)
    let oldClip = try legacyStore.make(title: "Practice by ear · 1.0–2.0 s", referenceURL: audio)
    let oldWritten = try legacyStore.make(title: "Practice by ear · my words", referenceURL: nil)
    let legacyDB = legacyDir.appendingPathComponent("Library.json")
    var legacyState = try JSONSerialization.jsonObject(with: Data(contentsOf: legacyDB))
      as! [String: Any]
    var legacyRows = legacyState["practices"] as! [[String: Any]]
    for index in legacyRows.indices {
      legacyRows[index].removeValue(forKey: "mode")
      legacyRows[index].removeValue(forKey: "clipOrigin")
    }
    legacyState["practices"] = legacyRows
    try JSONSerialization.data(withJSONObject: legacyState).write(to: legacyDB)
    let legacy = PracticeStore(directory: legacyDir)
    precondition(legacy.issue == nil && legacy.activeID == oldWritten)
    precondition(legacy.practice(oldClip)?.isByEar == true)
    precondition(legacy.practice(oldWritten)?.isByEar == false)

    // Model a process exit after copying media but before its snapshot write.
    let generated = directory.appendingPathComponent("IchidoAudio-\(UUID()).m4a")
    let oldGenerated = directory.appendingPathComponent("\(UUID()).caf")
    let unknown = directory.appendingPathComponent("unrelated.m4a")
    let bystander = directory.appendingPathComponent("\(UUID()).png")
    let generatedDirectory = directory.appendingPathComponent("IchidoAudio-\(UUID()).caf")
    let generatedLink = directory.appendingPathComponent("IchidoAudio-\(UUID()).caf")
    for location in [generated, oldGenerated, unknown, bystander] {
      try fm.copyItem(at: audio, to: location)
    }
    try fm.createDirectory(at: generatedDirectory, withIntermediateDirectories: false)
    try fm.createSymbolicLink(at: generatedLink, withDestinationURL: unknown)
    let cleaned = PracticeStore(directory: directory)
    precondition(cleaned.issue == nil && cleaned.activeID == freshSample)
    precondition(!fm.fileExists(atPath: generated.path) && !fm.fileExists(atPath: oldGenerated.path))
    precondition([unknown, bystander, generatedDirectory, generatedLink].allSatisfy {
      fm.fileExists(atPath: $0.path)
    })
    for practice in cleaned.practices {
      let reachable = practice.takes.map(\.file) + (practice.reference.map { [$0] } ?? [])
      precondition(reachable.allSatisfy { fm.fileExists(atPath: cleaned.url(for: $0).path) })
    }

    let missingDir = scratch.appendingPathComponent("missing")
    let original = PracticeStore(directory: missingDir)
    let lost = original.practice(try original.make(title: "Existing", referenceURL: audio))!
    let retained = original.url(for: lost.reference!)
    try fm.removeItem(at: missingDir.appendingPathComponent("Library.json"))
    let refused = PracticeStore(directory: missingDir)
    precondition(refused.issue != nil && fm.fileExists(atPath: retained.path))
    precondition(!fm.fileExists(atPath: missingDir.appendingPathComponent("Library.json").path))

    let database = directory.appendingPathComponent("Library.json")
    let corrupt = Data("not JSON".utf8)
    try corrupt.write(to: database)
    try fm.copyItem(at: audio, to: generated)
    let bad = PracticeStore(directory: directory)
    precondition(bad.issue != nil)
    do {
      _ = try bad.make(title: "Replacement", referenceURL: nil)
      preconditionFailure("Overwrote unreadable metadata")
    } catch PracticeStoreError.unavailable {}
    let preserved = try Data(contentsOf: database)
    precondition(preserved == corrupt && fm.fileExists(atPath: generated.path))
    print(
      "PracticeStore: persistence, selection, numbering, deletion retry, activation failure, sample reset, legacy decoding and safe orphan recovery passed"
    )
  }
}
