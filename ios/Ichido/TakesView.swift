import SwiftUI

struct TakesView: View {
  let practice: Practice
  @ObservedObject var audio: PracticeAudio
  @ObservedObject var store: PracticeStore
  let hideTitle: Bool
  @State private var earlierID: UUID?
  @State private var chosenID: UUID?
  @State private var removal: Take?
  @State private var issue: String?
  private var current: Practice? { store.practice(practice.id) }
  var body: some View {
    let eligible = current?.completeTakes ?? []
    StudioList {
      Section {
        Text(hideTitle ? "Line hidden for recall" : practice.title).font(.headline)
          .fixedSize(horizontal: false, vertical: true)
      }
      if let ref = practice.reference,
        let chosen = eligible.first(where: { $0.id == chosenID }) ?? eligible.last
      {
        StudioSection("Compare with reference") {
          PlaybackRow(
            audio: audio, title: "Reference, then Take \(chosen.number)",
            detail: "Hear them back to back",
            names: ["reference", "Take \(chosen.number)"],
            urls: [store.url(for: ref), store.url(for: chosen.file)])
          if eligible.count > 1 {
            chooser("Take", choices: eligible, selection: $chosenID, fallback: chosen)
          }
        }
      }
      if let (first, latest) = current?.historyComparison {
        let earlier = eligible.dropLast().first(where: { $0.id == earlierID }) ?? first
        StudioSection("Compare Takes") {
          PlaybackRow(
            audio: audio, title: "Take \(earlier.number), then Take \(latest.number)",
            detail: "Hear what changed",
            names: ["Take \(earlier.number)", "Take \(latest.number)"],
            urls: [store.url(for: earlier.file), store.url(for: latest.file)])
          if eligible.count > 2 {
            chooser(
              "Earlier Take", choices: Array(eligible.dropLast()), selection: $earlierID,
              fallback: earlier)
          }
        }
      }
      StudioSection("All Takes") {
        if current?.takes.isEmpty != false { Text("No Takes yet.").foregroundStyle(.secondary) }
        ForEach((current?.takes ?? []).reversed()) { take in
          PlaybackRow(
            audio: audio,
            title: (take.partial ? "Partial Take " : "Take ") + String(take.number),
            detail: take.createdLabel,
            names: [(take.partial ? "partial Take " : "Take ") + String(take.number)],
            urls: [store.url(for: take.file)]
          )
          .accessibilityIdentifier("take-\(take.number)")
        }
        .onDelete { offsets in
          let shown = Array((current?.takes ?? []).reversed())
          removal = offsets.first.map { shown[$0] }
        }
      }
    }
    .navigationTitle("Takes")
    .navigationBarTitleDisplayMode(.inline)
    .onDisappear { audio.stopPlaying() }
    .toolbar {
      if current?.takes.isEmpty == false {
        ToolbarItem(placement: .topBarTrailing) {
          EditButton()
        }
      }
    }
    .alert(
      "Delete this Take?",
      isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } })
    ) {
      Button("Delete", role: .destructive) {
        if let take = removal {
          audio.stopPlaying()
          do {
            try store.deleteTake(take.id, from: practice.id)
          } catch { issue = error.localizedDescription }
        }
        removal = nil
      }
      Button("Cancel", role: .cancel) { removal = nil }
    } message: {
      Text("Your other Takes and the reference won’t change.")
    }
    .alert(
      "Couldn’t finish that",
      isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })
    ) {
      Button("OK") { issue = nil }
    } message: {
      Text(issue ?? "")
    }
  }

  private func chooser(_ title: String, choices: [Take], selection: Binding<UUID?>, fallback: Take)
    -> some View
  {
    Picker(
      title,
      selection: Binding(
        get: {
          selection.wrappedValue.flatMap { id in
            choices.first(where: { $0.id == id })?.id
          } ?? fallback.id
        },
        set: {
          audio.stopPlaying()
          selection.wrappedValue = $0
        })
    ) {
      ForEach(choices) { take in Text("Take \(take.number)").tag(take.id) }
    }
  }
}
