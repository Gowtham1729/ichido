import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

private enum Page { case library, practice }
private enum Panel: Identifiable {
  case sample
  case clip(URL)
  case preview(UUID)
  case history(UUID)
  case settings, write
  var id: String {
    switch self {
    case .sample: "sample"
    case .clip(let url): "clip-" + url.absoluteString
    case .preview(let id): "preview-" + id.uuidString
    case .history(let id): "history-" + id.uuidString
    case .settings: "settings"
    case .write: "write"
    }
  }
}

struct ContentView: View {
  @StateObject private var store = PracticeStore()
  @StateObject private var audio = PracticeAudio()
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.openURL) private var openURL
  @State private var page: Page = .library
  @State private var panel: Panel?
  @State private var importing = false
  @State private var recordOwner: UUID?
  @State private var started = Date()
  @State private var recordingSheet = false
  @State private var requestingMic = false
  @State private var micExplanationPractice: UUID?
  @State private var denied = false
  @State private var note: String?
  @State private var error: String?
  @State private var draft = ""
  @State private var query = ""
  @State private var hideWords = false
  @State private var deleteID: UUID?
  @State private var unsaved: PendingTake?
  private struct PendingTake {
    let owner: UUID
    let file: URL
    let partial: Bool
    let timedOut: Bool
  }
  private var filtered: [Practice] {
    store.practices.reversed().filter {
      query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
    }
  }
  private var active: Practice? { store.practices.first { $0.id == store.activeID } }
  private func practice(_ id: UUID) -> Practice? { store.practice(id) }

  var body: some View {
    TabView(selection: $page) {
      NavigationStack { library }.tabItem {
        Label("Library", systemImage: "books.vertical").accessibilityIdentifier("libraryTab")
      }.tag(Page.library)
      NavigationStack { practicePage }.tabItem {
        Label("Practice", systemImage: "waveform").accessibilityIdentifier("practiceTab")
      }.tag(Page.practice)
    }
    .tint(.accentColor)
    .onChange(of: page) { _, _ in
      audio.stopPlaying()
      note = nil
    }
    .onAppear {
      audio.didInterrupt = { finish(partial: true) }
      audio.didReachLimit = { finish(partial: true, timedOut: true) }
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .background {
        audio.stopPlaying()
        if recordOwner != nil { finish(partial: true) }
      }
    }
    .onChange(of: audio.issue) { _, value in
      if let value {
        switch panel {
        case .clip, .sample: break
        default:
          error = value
          audio.issue = nil
        }
      }
    }
    .onReceive(store.$issue.compactMap { $0 }) {
      error = $0
      store.issue = nil
    }
    .fileImporter(isPresented: $importing, allowedContentTypes: [.audio]) { result in
      switch result {
      case .success(let url): panel = .clip(url)
      case .failure(let failure):
        if (failure as NSError).code != NSUserCancelledError {
          error = "The file couldn’t be opened. Try another audio file."
        }
      }
    }
    .sheet(
      item: $panel,
      onDismiss: {
        audio.stopPlaying()
        audio.issue = nil
      }
    ) { section in
      switch section {
      case .sample: ClipPicker(audio: audio, store: store, source: .sample, onOpen: open)
      case .clip(let url): ClipPicker(audio: audio, store: store, source: .file(url), onOpen: open)
      case .preview(let id), .history(let id):
        if let p = practice(id) {
          HistoryView(
            practice: p, preview: { if case .preview = section { true } else { false } }(),
            audio: audio, store: store, hideTitle: hideWords && active?.id == id,
            open: { try selectPractice(id) })
        }
      case .settings: SettingsScreen()
      case .write: writePanel
      }
    }
    .fullScreenCover(isPresented: $recordingSheet) { captureScreen.interactiveDismissDisabled() }
    .alert(
      "Recording stays on this iPhone",
      isPresented: Binding(
        get: { micExplanationPractice != nil },
        set: { if !$0 { micExplanationPractice = nil } }
      ), presenting: micExplanationPractice
    ) { id in
      Button("Continue") { startRecordingAfterExplanation(id) }
      Button("Not now", role: .cancel) {}
    } message: { _ in
      Text("Ichido uses the microphone only when you record a Take. You can listen and practice without granting access.")
    }
    .alert("Microphone access is off", isPresented: $denied) {
      Button("Open Settings") {
        if let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) }
      }
      Button("Not now", role: .cancel) {}
    } message: {
      Text(
        "You can still play your clips and saved Takes. Allow microphone access in Settings when you want to record."
      )
    }
    .alert(
      "Couldn’t finish that",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("OK") { error = nil }
    } message: {
      Text(error ?? "")
    }
    .confirmationDialog(
      "Delete this Practice and its Takes?",
      isPresented: Binding(get: { deleteID != nil }, set: { if !$0 { deleteID = nil } }),
      titleVisibility: .visible
    ) {
      Button("Delete Practice", role: .destructive) {
        if let id = deleteID {
          audio.stopPlaying()
          do { try store.deletePractice(id) } catch { self.error = error.localizedDescription }
          if practice(id) == nil, let pending = unsaved, pending.owner == id {
            try? FileManager.default.removeItem(at: pending.file)
            unsaved = nil
          }
        }
        deleteID = nil
      }
      Button("Cancel", role: .cancel) { deleteID = nil }
    }
  }

  private var library: some View {
    List {
      if store.practices.isEmpty {
        Section {
          VStack(alignment: .leading, spacing: 14) {
            Label("YOUR WORKSPACE", systemImage: "waveform").font(.caption.weight(.bold))
              .foregroundStyle(Color.accentColor)
            Text("Bring a line to practice.").font(.title.weight(.semibold)).fixedSize(
              horizontal: false, vertical: true)
            Text("Start with a clip you want to say in your own voice.").foregroundStyle(.secondary)
            Button {
              importing = true
            } label: {
              Label("Use a clip", systemImage: "waveform.badge.plus").frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).tint(Color(red: 0.02, green: 0.34, blue: 0.67))
              .foregroundStyle(.white).controlSize(.large)
            Button {
              sample()
            } label: {
              Label("Try the sample", systemImage: "play.circle").frame(maxWidth: .infinity)
            }.buttonStyle(.bordered).controlSize(.large)
            Button("Write a line instead") {
              draft = ""
              panel = .write
            }.font(.callout).buttonStyle(.borderless)
          }.padding(.vertical, 10)
        }
      } else {
        Section {
          Button {
            importing = true
          } label: {
            Label {
              VStack(alignment: .leading) {
                Text("Use a clip").bold()
                Text("An audio file on this iPhone").font(.caption).foregroundStyle(.secondary)
              }
            } icon: {
              Image(systemName: "waveform.badge.plus")
            }
          }
          if let active {
            Button {
              open(active.id)
            } label: {
              Label {
                VStack(alignment: .leading, spacing: 2) {
                  Text("Resume Practice")
                  Text(active.title).font(.caption).foregroundStyle(.secondary)
                }
              } icon: {
                Image(systemName: "play.fill")
              }
            }
          }
        }
      }
      Section("Saved Practices") {
        if store.practices.isEmpty {
          Text("Your lines and Takes will appear here.").foregroundStyle(.secondary)
        }
        if !query.isEmpty && filtered.isEmpty {
          Text("No matching Practices.").foregroundStyle(.secondary)
        }
        ForEach(filtered) { p in
          Button {
            audio.stopPlaying()
            panel = .preview(p.id)
          } label: {
            HStack {
              VStack(alignment: .leading, spacing: 5) {
                Text(p.title).font(.headline).foregroundStyle(.primary)
                Text(p.libraryDetail).font(.caption).foregroundStyle(.secondary)
                Text(p.takeCountLabel).font(.subheadline).foregroundStyle(.secondary)
              }
              Spacer()
              Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
          }
          .accessibilityLabel(p.previewAccessibilityLabel)
          .accessibilityHint("Previews this Practice without changing the active one")
          .accessibilityIdentifier(p.previewAccessibilityID)
          .swipeActions { Button("Delete", role: .destructive) { deleteID = p.id } }
          .accessibilityAction(named: "Delete Practice") { deleteID = p.id }
        }
      }
    }
    .navigationTitle("Library")
    .searchable(text: $query, prompt: "Search Practices")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Button {
          panel = .settings
        } label: {
          Image(systemName: "gearshape")
        }.accessibilityLabel("Settings")
      }
      ToolbarItem(placement: .topBarTrailing) {
        Menu {
          Button("Use a clip", systemImage: "waveform.badge.plus") { importing = true }
          Button("Try the sample", systemImage: "play.circle") { sample() }
          Button("Write a line instead", systemImage: "pencil") {
            draft = ""
            panel = .write
          }
        } label: {
          Label("Add a Practice", systemImage: "plus")
        }
        .accessibilityLabel("Add a Practice")
      }
    }
  }

  @ViewBuilder private var practicePage: some View {
    if let p = active {
      VStack(spacing: 0) {
        List {
          Section {
            VStack(alignment: .leading, spacing: 12) {
              let byEar = p.isByEar
              Label(
                byEar ? "AUDIO CLIP" : p.sample ? "SAMPLE LINE" : "WRITTEN LINE",
                systemImage: "quote.opening"
              ).font(.caption.weight(.bold)).foregroundStyle(Color.accentColor)
              Text(byEar ? "Practice by ear" : hideWords ? "Say the line from memory." : p.title)
                .font(.title.weight(.semibold)).lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("activeLine")
              if byEar {
                if p.clipOrigin != nil {
                  Text(p.title).font(.headline).lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("activeClipName")
                  Text(p.libraryDetail).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                Text("Listen to the reference, then record your version.").foregroundStyle(
                  .secondary)
              } else {
                Button {
                  hideWords.toggle()
                } label: {
                  Label(
                    hideWords ? "Show words" : "Hide words",
                    systemImage: hideWords ? "eye" : "eye.slash")
                }.buttonStyle(.bordered)
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
          }
          if let pending = unsaved, pending.owner != p.id {
            Section("Take not saved") {
              Button("Return to the unsaved Take") { open(pending.owner) }
            }
          }
          if let unsaved, unsaved.owner == p.id {
            Section("Take not saved") {
              Text(
                "Your recording is still available for this session. Free some space and try again."
              )
              Button("Retry saving") { persist(unsaved) }
              Button("Discard unsaved Take", role: .destructive) {
                try? FileManager.default.removeItem(at: unsaved.file)
                self.unsaved = nil
              }
            }
          }
          if let note { Section { Label(note, systemImage: "info.circle").font(.subheadline) } }
          Section("Echo") {
            EchoComparison(
              hasReference: p.reference != nil, latestTakeNumber: p.completeTakes.last?.number
            ) {
              if let reference = p.reference, let latest = p.completeTakes.last {
                audio.play([store.url(for: reference), store.url(for: latest.file)])
              }
            }
          }
          Section("Listen") {
            if let ref = p.reference { listen("Play reference", [ref]) }
            if let take = p.completeTakes.last { listen("Play Take \(take.number)", [take.file]) }
            if p.reference == nil && p.takes.isEmpty {
              Text("Record your first Take to hear it here.").foregroundStyle(.secondary)
            }
          }
          if let (previous, latest) = p.practiceComparison {
            Section("Compare Takes") {
              listen(
                "Before and now: Take \(previous.number), then \(latest.number)",
                [previous.file, latest.file])
            }
          }
        }
        // A separate control region keeps scrolling content away from Record’s hit target.
        .clipped()
        VStack(spacing: 4) {
          if audio.isPlaying {
            Button {
              audio.stopPlaying()
            } label: {
              Label("Stop playback", systemImage: "stop.fill")
                .frame(maxWidth: .infinity, minHeight: 44)
            }.buttonStyle(.bordered)
          }
          Button {
            start(p.id)
          } label: {
            Label(requestingMic ? "Opening microphone…" : "Record a Take", systemImage: "mic.fill")
              .frame(maxWidth: .infinity, minHeight: 32)
          }
          .accessibilityIdentifier("recordTake").buttonStyle(.borderedProminent).tint(
            Color(red: 0.02, green: 0.34, blue: 0.67)
          ).foregroundStyle(.white).controlSize(.large).disabled(requestingMic || unsaved != nil)
        }
        .padding(.horizontal).padding(.vertical, 6).background(.bar)
      }
      .navigationTitle("Practice")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            audio.stopPlaying()
            panel = .history(p.id)
          } label: {
            HStack(spacing: 5) {
              Image(systemName: "clock.arrow.circlepath")
              Text(p.takes.count, format: .number).font(.subheadline.monospacedDigit())
            }
          }
          .accessibilityLabel("Take history (" + String(p.takes.count) + ")")
          .accessibilityIdentifier("historyToolbar")
        }
      }
    } else {
      VStack(spacing: 18) {
        Image(systemName: "waveform").font(.largeTitle).foregroundStyle(Color.accentColor)
        Text("Pick a line first").font(.title2.bold())
        Text("Choose a clip or start with the sample in Library.").foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
        Button("Go to Library") { page = .library }.buttonStyle(.borderedProminent).tint(
          Color(red: 0.02, green: 0.34, blue: 0.67)
        ).foregroundStyle(.white)
      }.padding().navigationTitle("Practice")
    }
  }
  private func listen(_ title: String, _ filenames: [String]) -> some View {
    Button {
      audio.play(filenames.map(store.url(for:)))
    } label: {
      Label(title, systemImage: filenames.count > 1 ? "play.square.stack" : "play.circle")
    }
  }

  private var writePanel: some View {
    NavigationStack {
      Form {
        Section("Your sentence") {
          TextField("A line you want to say", text: $draft, axis: .vertical).lineLimit(2...8)
        }
        Text("Up to 30 words. No recording is made until you tap Record.").font(.footnote)
      }.navigationTitle("Write a line").toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { panel = nil } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Use line") {
            do { open(try store.make(title: draft, referenceURL: nil)) } catch {
              self.error = error.localizedDescription
            }
          }.disabled(
            draft.split(whereSeparator: \.isWhitespace).count > 30
              || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
    }
  }

  private var captureScreen: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Label("RECORDING", systemImage: "mic.fill").font(.headline).foregroundStyle(.red)
          .accessibilityAddTraits(.isHeader)
        if let id = recordOwner, let p = practice(id) {
          let title = p.isByEar
            ? "Practice by ear"
            : (hideWords ? "Say the line from memory" : p.title)
          Text(title).font(.largeTitle.weight(.semibold)).lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
        }
        TimelineView(.periodic(from: started, by: 1)) { ctx in
          let elapsed = max(0, min(30, Int(ctx.date.timeIntervalSince(started))))
          Text(String(format: "0:%02d", elapsed))
            .font(.system(.largeTitle, design: .monospaced))
            .accessibilityLabel("Recording time")
            .accessibilityValue(elapsed == 1 ? "1 second" : "\(elapsed) seconds")
        }
        Label(audio.microphoneName, systemImage: "mic").font(.subheadline)
        Text("Stops after 30 seconds.").foregroundStyle(.secondary)
      }.frame(maxWidth: .infinity, alignment: .leading)
        .padding(24)
    }
    .safeAreaInset(edge: .bottom) {
      VStack(spacing: 8) {
        Button {
          finish(partial: false)
        } label: {
          Label("Stop and save Take", systemImage: "stop.fill").frame(maxWidth: .infinity)
        }.buttonStyle(.borderedProminent).tint(Color(red: 0.02, green: 0.34, blue: 0.67))
          .foregroundStyle(.white).controlSize(.large)
        Button("Discard this recording", role: .destructive) { discard() }
          .frame(maxWidth: .infinity, minHeight: 44)
      }
      .padding(.horizontal, 24).padding(.vertical, 8)
      .background(.bar)
    }
  }

  private func sample() {
    if let p = store.practices.first(where: \.sample) { open(p.id) } else { panel = .sample }
  }
  private func open(_ id: UUID) {
    do { try selectPractice(id) } catch { self.error = error.localizedDescription }
  }
  private func selectPractice(_ id: UUID) throws {
    try store.activate(id)
    audio.stopPlaying()
    panel = nil
    page = .practice
    note = nil
    hideWords = false
  }
  private func start(_ id: UUID) {
    guard !requestingMic, recordOwner == nil else { return }
    if AVAudioApplication.shared.recordPermission == .undetermined {
      micExplanationPractice = id
    } else {
      startRecordingAfterExplanation(id)
    }
  }

  private func startRecordingAfterExplanation(_ id: UUID) {
    guard !requestingMic, recordOwner == nil else { return }
    requestingMic = true
    note = nil
    audio.stopPlaying()
    Task { @MainActor in
      defer { requestingMic = false }
      guard await audio.requestMic() else {
        denied = true
        return
      }
      guard scenePhase != .background, page == .practice, active?.id == id else { return }
      do {
        let temporary = try PracticeAudio.stagingFile(extension: "m4a")
        try audio.beginRecording(to: temporary)
        recordOwner = id
        started = Date()
        recordingSheet = true
      } catch { self.error = error.localizedDescription }
    }
  }
  private func finish(partial: Bool, timedOut: Bool = false) {
    guard let owner = recordOwner else { return }
    recordOwner = nil
    let temp = audio.finishRecording()
    recordingSheet = false
    guard let temp else {
      note = "No playable audio was recovered. Your earlier Takes are safe."
      return
    }
    do {
      // A nonempty container header is not evidence of playable audio.
      // In particular, a denial or interruption at time zero is not a Take.
      let recorded = try AVAudioFile(forReading: temp)
      guard recorded.length > 0, recorded.processingFormat.sampleRate > 0 else {
        try? FileManager.default.removeItem(at: temp)
        note = "No playable audio was recovered. Your earlier Takes are safe."
        return
      }
      persist(PendingTake(owner: owner, file: temp, partial: partial, timedOut: timedOut))
    } catch {
      note = "No playable audio was recovered. Your earlier Takes are safe."
      try? FileManager.default.removeItem(at: temp)
    }
  }
  private func persist(_ pending: PendingTake) {
    do {
      try store.appendTake(to: pending.owner, file: pending.file, partial: pending.partial)
      try? FileManager.default.removeItem(at: pending.file)
      unsaved = nil
      if !pending.partial && pending.owner == active?.id { hideWords = false }
      if pending.timedOut {
        note = "30-second limit reached. A partial Take is in History."
      } else if pending.partial {
        note = "Recording interrupted. A partial Take is in History."
      } else {
        note = "Take saved. Play it back when you’re ready."
      }
    } catch {
      unsaved = pending
      note = nil
      self.error =
        "The Take hasn’t been saved. Retry saving from this Practice or discard the temporary recording."
    }
  }
  private func discard() {
    recordOwner = nil
    if let temp = audio.finishRecording() { try? FileManager.default.removeItem(at: temp) }
    recordingSheet = false
  }
}

private struct HistoryView: View {
  let practice: Practice
  let preview: Bool
  @ObservedObject var audio: PracticeAudio
  @ObservedObject var store: PracticeStore
  let hideTitle: Bool
  let open: () throws -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var removal: Take?
  @State private var editingTakes = false
  @State private var issue: String?
  private var current: Practice? { store.practice(practice.id) }
  var body: some View {
    NavigationStack {
      List {
        Section {
          Text(hideTitle ? "Line hidden for recall" : practice.title).font(.title2.bold())
            .lineLimit(nil).fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
          if practice.isByEar {
            Text(practice.libraryDetail).font(.caption).foregroundStyle(.secondary)
          }
          if let ref = practice.reference {
            Button {
              audio.play([store.url(for: ref)])
            } label: {
              Label("Play reference", systemImage: "play.circle")
            }
          }
          if preview {
            Button("Open in Practice") {
              do { try open() } catch { issue = error.localizedDescription }
            }
          }
          if audio.isPlaying { Button("Stop playback") { audio.stopPlaying() } }
        }
        let eligible = current?.completeTakes ?? []
        if let (first, latest) = current?.historyComparison {
          Section("Compare to latest") {
            Button {
              audio.play([store.url(for: first.file), store.url(for: latest.file)])
            } label: {
              Label(
                "First and latest: Take \(first.number), then \(latest.number)",
                systemImage: "play.square.stack")
            }
            if eligible.count > 2 {
              Menu("Choose another earlier Take") {
                ForEach(Array(eligible.dropLast())) { earlier in
                  Button("Take \(earlier.number), then Take \(latest.number)") {
                    audio.play([store.url(for: earlier.file), store.url(for: latest.file)])
                  }
                }
              }
            }
          }
        }
        Section("Recorded Takes") {
          if current?.takes.isEmpty != false { Text("No Takes yet.").foregroundStyle(.secondary) }
          ForEach((current?.takes ?? []).reversed()) { take in
            if editingTakes {
              Button(role: .destructive) { removal = take } label: {
                Label {
                  takeDetails(take)
                } icon: {
                  Image(systemName: "minus.circle")
                }
              }
              .accessibilityLabel(
                take.partial
                  ? "Delete partial Take \(take.number), \(take.createdLabel)"
                  : "Delete Take \(take.number), \(take.createdLabel)")
              .accessibilityIdentifier("edit-take-\(take.number)")
            } else {
              Button {
                audio.play([store.url(for: take.file)])
              } label: {
                Label {
                  takeDetails(take)
                } icon: {
                  Image(systemName: "play.circle")
                }
              }
              .accessibilityIdentifier("take-\(take.number)")
              .accessibilityAction(named: "Delete Take \(take.number)") { removal = take }
              .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button(role: .destructive) { removal = take } label: {
                  Label("Delete", systemImage: "trash")
                }
              }
            }
          }
        }
      }
      .navigationTitle(preview ? "Preview" : "Take history")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
        if current?.takes.isEmpty == false {
          ToolbarItem(placement: .topBarTrailing) {
            Button(editingTakes ? "Done editing" : "Edit") {
              audio.stopPlaying()
              editingTakes.toggle()
            }
            .accessibilityIdentifier("historyEdit")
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
              if current?.takes.isEmpty != false { editingTakes = false }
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
  }
  private func takeDetails(_ take: Take) -> some View {
    VStack(alignment: .leading, spacing: 3) {
      Text("Take \(take.number)")
      if take.partial {
        Text("Partial · interrupted").font(.caption).foregroundStyle(Color.secondary)
      }
      Text(take.createdLabel).font(.caption).foregroundStyle(Color.secondary)
    }
    .fixedSize(horizontal: false, vertical: true)
  }

}

private struct SettingsScreen: View {
  private static var license: String {
    guard let url = Bundle.main.url(forResource: "SampleCredits", withExtension: "txt"),
      let text = try? String(contentsOf: url, encoding: .utf8)
    else {
      return "License information is unavailable."
    }
    return text
  }
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      Form {
        Section("About Ichido") {
          Text(
            "Rehearse one real line at a time. Listen to the reference and your Takes to hear what changed."
          )
        }
        Section("Privacy") {
          Label("Stored on this iPhone", systemImage: "iphone")
          Text(
            "There’s no account or cloud sync. You can delete individual Takes in History and Practices in Library."
          )
        }
        Section("Sample credits") {
          Text(
            "The review can move to Friday. Original sample text, spoken by a synthetic English voice from CMU Flite. No speech download is needed."
          )
          NavigationLink("Sample license") {
            ScrollView {
              Text(Self.license).font(.footnote).frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .navigationTitle("Sample license")
          }
        }
      }.navigationTitle("Settings").toolbar {
        ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
      }
    }
  }
}
