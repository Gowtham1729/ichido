import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

private enum AppTab { case library, new, profile }
private enum LibraryRoute: Hashable {
  case practice(UUID)
  case takes(UUID)
}
private enum NewRoute: Hashable {
  case clip(URL)
  case sample, write
}

struct ContentView: View {
  @Environment(\.dynamicTypeSize) private var textSize
  @StateObject private var store = PracticeStore()
  @StateObject private var audio = PracticeAudio()
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.openURL) private var openURL
  @AppStorage("welcomeSeen") private var welcomeSeen = false
  @State private var tab: AppTab = .library
  @State private var libraryPath: [LibraryRoute] = []
  @State private var newPath: [NewRoute] = []
  @State private var importing = false
  @State private var recordOwner: UUID?
  @State private var started = Date()
  @State private var recordingScreen = false
  @State private var requestingMic = false
  @State private var micExplanationPractice: UUID?
  @State private var denied = false
  @State private var note: String?
  @State private var error: String?
  @State private var draft = ""
  @State private var query = ""
  @State private var hiddenLineID: UUID?
  @State private var deleteID: UUID?
  @State private var unsaved: PendingTake?

  private struct PendingTake {
    let owner: UUID
    let file: URL
    let partial: Bool
    let timedOut: Bool
  }

  private func practice(_ id: UUID) -> Practice? { store.practice(id) }
  private func libraryTitle(_ practice: Practice) -> String {
    practice.id == hiddenLineID ? "Line hidden for recall" : practice.title
  }
  private var filtered: [Practice] {
    store.practices.reversed().filter {
      query.isEmpty || libraryTitle($0).localizedCaseInsensitiveContains(query)
    }
  }

  var body: some View {
    TabView(selection: $tab) {
      NavigationStack(path: $libraryPath) {
        library.navigationDestination(for: LibraryRoute.self) { route in
          switch route {
          case .practice(let id):
            if let p = practice(id) { practicePage(p) }
          case .takes(let id):
            if let p = practice(id) {
              TakesView(practice: p, audio: audio, store: store, hideTitle: hiddenLineID == id)
            }
          }
        }
      }
      .tabItem { Label("Library", systemImage: "books.vertical") }.tag(AppTab.library)
      NavigationStack(path: $newPath) {
        newPractice.navigationDestination(for: NewRoute.self) { route in
          Group {
            switch route {
            case .clip(let url):
              ClipPicker(audio: audio, store: store, source: .file(url), onOpen: open)
            case .sample: ClipPicker(audio: audio, store: store, source: .sample, onOpen: open)
            case .write: writePage
            }
          }
          .toolbar(.hidden, for: .tabBar)
        }
      }
      .tabItem { Label("New", systemImage: "plus.circle.fill") }.tag(AppTab.new)
      NavigationStack { ProfileView(store: store) }
        .tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag(AppTab.profile)
    }
    .onChange(of: libraryPath) { _, _ in note = nil }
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
      // The clip and sample screens show their own audio problems in place.
      guard let value, tab != .new || newPath.isEmpty else { return }
      error = value
      audio.issue = nil
    }
    .onReceive(store.$issue.compactMap { $0 }) {
      error = $0
      store.issue = nil
    }
    .fullScreenCover(isPresented: $recordingScreen) { recordingPage }
    .fullScreenCover(isPresented: Binding(get: { !welcomeSeen }, set: { welcomeSeen = !$0 })) {
      WelcomeView { welcomeSeen = true }
    }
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
      Text(
        "Ichido uses the microphone only when you record a Take. You can play clips and saved Takes without microphone access."
      )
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

  // MARK: Library

  private var library: some View {
    StudioList {
      if query.isEmpty, store.practices.count > 1,
        let last = store.practices.first(where: { $0.id == store.activeID })
      {
        Section {
          NavigationLink(value: LibraryRoute.practice(last.id)) {
            HStack(spacing: 14) {
              RowIcon(symbol: "arrow.clockwise")
              VStack(alignment: .leading, spacing: 2) {
                Text("Continue").font(.headline)
                Text(libraryTitle(last)).font(.subheadline).foregroundStyle(.secondary)
                  .lineLimit(2)
              }
            }
          }
          .accessibilityIdentifier("continuePractice")
        }
      }
      if !store.practices.isEmpty {
        StudioSection("Practices") {
          ForEach(filtered) { p in
            NavigationLink(value: LibraryRoute.practice(p.id)) {
              HStack(spacing: 14) {
                RowIcon(symbol: p.reference == nil ? "text.quote" : "waveform")
                VStack(alignment: .leading, spacing: 2) {
                  Text(libraryTitle(p)).fontWeight(.medium)
                  Text(p.takeCountLabel + " · " + p.libraryDetail)
                    .font(.subheadline).foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
              }
            }
            .accessibilityLabel(p.previewAccessibilityLabel(title: libraryTitle(p)))
            .accessibilityIdentifier(p.previewAccessibilityID)
            .swipeActions { Button("Delete", role: .destructive) { deleteID = p.id } }
          }
        }
      }
    }
    .overlay {
      if store.practices.isEmpty {
        ContentUnavailableView {
          Label("No Practices yet", systemImage: "waveform")
        } description: {
          Text("A Practice is one line you want to say well.")
        } actions: {
          Button("New Practice") { tab = .new }.mainAction()
        }
      } else if filtered.isEmpty {
        ContentUnavailableView.search(text: query)
      }
    }
    .navigationTitle("Library")
    .searchable(text: $query, prompt: "Search Practices")
  }

  // MARK: New Practice

  private var newPractice: some View {
    StudioList {
      Section {
        newRow("Use a clip", "An audio file from Files", "folder") { importing = true }
        newRow("Try the sample", "A short line, ready to play", "waveform") {
          if let p = store.practices.first(where: \.sample) {
            open(p.id)
          } else {
            newPath.append(.sample)
          }
        }
        newRow("Write a line", "Type or paste one sentence", "pencil") { newPath.append(.write) }
      } footer: {
        Text("Works offline. Nothing leaves this iPhone.")
      }
    }
    .navigationTitle("New Practice")
    .fileImporter(isPresented: $importing, allowedContentTypes: [.audio]) { result in
      switch result {
      case .success(let url): newPath.append(.clip(url))
      case .failure(let failure):
        if (failure as NSError).code != NSUserCancelledError {
          error = "The file couldn’t be opened. Try another audio file."
        }
      }
    }
  }

  private func newRow(
    _ title: String, _ detail: String, _ symbol: String, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: 14) {
        RowIcon(symbol: symbol)
        VStack(alignment: .leading, spacing: 2) {
          Text(title).foregroundStyle(Color.primary)
          Text(detail).font(.subheadline).foregroundStyle(Color.secondary)
        }
        Spacer(minLength: 0)
        Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
          .foregroundStyle(Color.secondary.opacity(0.6)).accessibilityHidden(true)
      }
      .contentShape(Rectangle())
    }
    .accessibilityLabel(title)
    .accessibilityHint(detail)
  }

  private var writePage: some View {
    let wordCount = draft.split(whereSeparator: \.isWhitespace).count
    let limit = 30
    let excess = wordCount - limit
    return StudioList {
      Section {
        TextField("A line you want to say", text: $draft, axis: .vertical).lineLimit(3...8)
      } footer: {
        if excess > 0 {
          Text(
            excess == 1
              ? "Remove 1 word to use this line." : "Remove \(excess) words to use this line."
          )
          .fontWeight(.semibold).foregroundStyle(.primary)
          .accessibilityIdentifier("wordLimitWarning")
        } else {
          Text("Up to \(limit) words. You record on the next screen.")
        }
      }
    }
    .navigationTitle("Write a line")
    .navigationBarTitleDisplayMode(.inline)
    .safeAreaInset(edge: .bottom) {
      Button {
        do {
          open(try store.make(title: draft, referenceURL: nil))
          draft = ""
        } catch { self.error = error.localizedDescription }
      } label: {
        Text("Use line").fontWeight(.semibold).frame(maxWidth: .infinity)
      }
      .mainAction()
      .disabled(wordCount == 0 || excess > 0)
      .padding()
    }
  }

  // MARK: Practice

  private func practicePage(_ p: Practice) -> some View {
    let hidden = hiddenLineID == p.id
    let latest = p.completeTakes.last
    return StudioList {
      Section {
        VStack(alignment: .leading, spacing: 10) {
          let header =
            textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout())
          header {
            Eyebrow(kind(p))
            if !p.isByEar {
              if !textSize.isAccessibilitySize { Spacer() }
              Button(
                hidden ? "Show words" : "Hide words", systemImage: hidden ? "eye" : "eye.slash"
              ) { hiddenLineID = hidden ? nil : p.id }
              .font(.subheadline.weight(.semibold))
              .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.small)
            }
          }
          Text(p.isByEar ? "Practise by ear" : hidden ? "Say the line from memory." : p.title)
            .font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("activeLine")
          if p.isByEar {
            Text(p.title).font(.subheadline).accessibilityIdentifier("activeClipName")
            Text(p.libraryDetail).font(.footnote).foregroundStyle(.secondary)
          }
        }
        .padding(.vertical, 4)
      }

      if let note {
        Section { Label(note, systemImage: "info.circle").font(.subheadline) }
      }
      if let unsaved {
        Section {
          if unsaved.owner == p.id {
            Text(
              "Take not saved. Your recording is still available for this session. Free some space and try again."
            )
            Button("Retry saving") { persist(unsaved) }
            Button("Discard unsaved Take", role: .destructive) {
              try? FileManager.default.removeItem(at: unsaved.file)
              self.unsaved = nil
            }
          } else {
            Button("Return to the unsaved Take") { open(unsaved.owner) }
          }
        }
      }

      if p.reference != nil || latest != nil {
        StudioSection("Listen") {
          if let ref = p.reference {
            PlaybackRow(
              audio: audio, title: "Reference", detail: "The whole line",
              names: ["reference"], urls: [store.url(for: ref)])
          }
          if let latest {
            PlaybackRow(
              audio: audio, title: "Take \(latest.number)", detail: "Your latest Take",
              names: ["Take \(latest.number)"], urls: [store.url(for: latest.file)])
          }
          if let ref = p.reference, let latest {
            PlaybackRow(
              audio: audio, title: "Compare with reference",
              detail: "Reference, then Take \(latest.number)",
              names: ["reference", "Take \(latest.number)"],
              urls: [store.url(for: ref), store.url(for: latest.file)])
          }
          if let (before, now) = p.practiceComparison {
            PlaybackRow(
              audio: audio, title: "Before and now",
              detail: "Take \(before.number), then Take \(now.number)",
              names: ["Take \(before.number)", "Take \(now.number)"],
              urls: [store.url(for: before.file), store.url(for: now.file)])
          }
        }
      }

      Section {
        NavigationLink(value: LibraryRoute.takes(p.id)) {
          LabeledContent("All Takes", value: p.takes.count, format: .number)
        }
        .accessibilityIdentifier("allTakes")
      } footer: {
        if p.reference == nil && p.practiceComparison == nil {
          Text(
            latest == nil
              ? "Record this line twice to hear your Takes back to back."
              : "Record again to compare your two Takes.")
        }
      }
    }
    .listSectionSpacing(.compact)
    .navigationTitle("Practice")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar(.hidden, for: .tabBar)
    .safeAreaInset(edge: .bottom) {
      RoundAction(
        title: requestingMic ? "Opening microphone…" : "Record a Take", symbol: "mic.fill",
        color: .brandFill
      ) { start(p.id) }
      .disabled(requestingMic || unsaved != nil)
      .accessibilityIdentifier("recordTake")
      .background(Color.studioBackground)
    }
    .onAppear { enter(p.id) }
    .onDisappear { audio.stopPlaying() }
  }

  private func kind(_ p: Practice) -> String {
    if p.isByEar { return "Audio clip" }
    return p.sample ? "Sample line" : "Written line"
  }

  /// Opening a Practice makes it the one that Continue returns to.
  private func enter(_ id: UUID) {
    if hiddenLineID != id { hiddenLineID = nil }
    do { try store.activate(id) } catch { self.error = error.localizedDescription }
  }

  /// Show a Practice from anywhere. Back always leads to Library.
  private func open(_ id: UUID) {
    audio.stopPlaying()
    libraryPath = [.practice(id)]
    tab = .library
    newPath = []
  }

  // MARK: Recording

  private var recordingPage: some View {
    ScrollView {
      VStack(spacing: 24) {
        Label("Recording", systemImage: "mic.fill").font(.headline).foregroundStyle(.red)
          .accessibilityAddTraits(.isHeader)
        if let id = recordOwner, let p = practice(id) {
          Text(
            p.isByEar
              ? "Practise by ear" : hiddenLineID == id ? "Say the line from memory." : p.title
          )
          .font(.title.bold()).fixedSize(horizontal: false, vertical: true)
        }
        TimelineView(.periodic(from: started, by: 1)) { ctx in
          let elapsed = max(0, min(30, Int(ctx.date.timeIntervalSince(started))))
          Text(String(format: "0:%02d", elapsed))
            .font(.system(.largeTitle, design: .rounded).monospacedDigit())
            .accessibilityLabel("Recording time")
            .accessibilityValue(elapsed == 1 ? "1 second" : "\(elapsed) seconds")
        }
        VStack(spacing: 4) {
          Label(audio.microphoneName, systemImage: "mic")
          Text("Stops after 30 seconds.")
        }
        .font(.subheadline).foregroundStyle(.secondary)
      }
      .multilineTextAlignment(.center)
      .frame(maxWidth: .infinity)
      .padding(.horizontal, 24).padding(.top, 72)
    }
    .background(Color.studioBackground)
    .safeAreaInset(edge: .bottom) {
      VStack(spacing: 4) {
        RoundAction(title: "Stop and save Take", symbol: "stop.fill", color: .red) {
          finish(partial: false)
        }
        Button("Discard this recording", role: .destructive) { discard() }
          .frame(minHeight: 44)
      }
      .background(Color.studioBackground)
    }
  }

  private func start(_ id: UUID) {
    guard !requestingMic, recordOwner == nil else { return }
    audio.stopPlaying()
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
      guard scenePhase != .background, tab == .library, libraryPath.last == .practice(id) else {
        return
      }
      do {
        let temporary = try PracticeAudio.stagingFile(extension: "m4a")
        try audio.beginRecording(to: temporary)
        recordOwner = id
        started = Date()
        recordingScreen = true
      } catch { self.error = error.localizedDescription }
    }
  }
  private func finish(partial: Bool, timedOut: Bool = false) {
    guard let owner = recordOwner else { return }
    recordOwner = nil
    let temp = audio.finishRecording()
    recordingScreen = false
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
      if !pending.partial && pending.owner == hiddenLineID { hiddenLineID = nil }
      if pending.timedOut {
        note = "30-second limit reached. A partial Take is in Takes."
      } else if pending.partial {
        note = "Recording interrupted. A partial Take is in Takes."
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
    recordingScreen = false
  }
}
