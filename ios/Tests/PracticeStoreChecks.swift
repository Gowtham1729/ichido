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
        try Data([1, 2, 3]).write(to: audio) // Persistence fixture, not playback audio.
        let directory = scratch.appendingPathComponent("store")
        // The same selection helpers drive the actual Practice and History controls.
        let comparison = PracticeStore(directory: scratch.appendingPathComponent("comparison"))
        let line = try comparison.make(title:"A second look",referenceURL:nil)
        for partial in [false, true, false, false, true] {
            try comparison.appendTake(to:line,file:audio,partial:partial)
        }
        let chosen = comparison.practices[0]
        precondition(chosen.practiceComparison?.0.number == 3 && chosen.practiceComparison?.1.number == 4)
        precondition(chosen.historyComparison?.0.number == 1 && chosen.historyComparison?.1.number == 4)
        precondition(chosen.takes.count == 5 && chosen.completeTakes.count == 3)
        let store = PracticeStore(directory: directory)
        precondition(store.practices.isEmpty && store.activeID == nil && store.issue == nil)
        let a = try store.make(title: "A", referenceURL: audio)
        let b = try store.make(title: "B", referenceURL: nil)
        store.activate(a)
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
        print("PracticeStore: persistence, selection, numbering, deletion, sample reset and corruption checks passed")
    }
}
