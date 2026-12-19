import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

private enum Page { case library, practice }
private enum Panel: Identifiable {
  case sample
  case clip(URL)
  case settings, write
  var id: String {
    switch self {
    case .sample: "sample"
    case .clip(let url): "clip-" + url.absoluteString
    case .settings: "settings"
    case .write: "write"
    }
  }
}

struct ContentView: View {
  @StateObject private var store = PracticeStore()
  @StateObject private var audio = PracticeAudio()
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.openURL) private var openURL
  @State private var page: Page = .library
  @State private var savedID: UUID?
  @State private var historyID: UUID?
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
  @State private var hiddenLineID: UUID?
  @State private var deleteID: UUID?
  @State private var unsaved: PendingTake?

  private var hideWords: Bool { hiddenLineID != nil && hiddenLineID == store.activeID }
  private func libraryTitle(_ practice: Practice) -> String {
    practice.id == hiddenLineID ? "Line hidden for recall" : practice.title
  }

  private struct PendingTake {
    let owner: UUID
    let file: URL
    let partial: Bool
    let timedOut: Bool
  }
  private var filtered: [Practice] {
    store.practices.reversed().filter {
      query.isEmpty || libraryTitle($0).localizedCaseInsensitiveContains(query)
    }
  }
  private var active: Practice? { store.practices.first { $0.id == store.activeID } }
  private func practice(_ id: UUID) -> Practice? { store.practice(id) }

  var body: some View {
    TabView(selection: $page) {
      NavigationStack {
        library.navigationDestination(item: $savedID) { id in
          if let p = practice(id) {
            HistoryView(
              practice: p, preview: true, audio: audio, store: store,
              hideTitle: hideWords && active?.id == id, open: { try selectPractice(id) })
          }
        }
      }.tabItem {
        Label("Library", systemImage: "books.vertical").accessibilityIdentifier("libraryTab")
      }.tag(Page.library)
      NavigationStack {
        practicePage.navigationDestination(item: $historyID) { id in
          if let p = practice(id) {
            HistoryView(
              practice: p, preview: false, audio: audio, store: store,
              hideTitle: hideWords && active?.id == id, open: { try selectPractice(id) })
          }
        }
      }.tabItem {
        Label("Practice", systemImage: "waveform").accessibilityIdentifier("practiceTab")
      }.tag(Page.practice)
    }
    .tint(.accentColor)
    .onChange(of: page) { _, _ in
      audio.stopPlaying()
      note = nil
      historyID = nil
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

  private var library: some View {
    List {
      if store.practices.isEmpty {
        Section {
          VStack(alignment: .leading, spacing: 10) {
            Label("ICHIDO", systemImage: "waveform").font(.caption.bold())
            Text("Practise one line at a time").font(.title.bold())
            Text("Listen to a clip, record your voice and compare.").font(.subheadline)
          }.lineHeader()
        }
        Section {
          VStack(spacing: 12) {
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
          }.padding(.vertical, 4)
        }
      } else if query.isEmpty {
        Section {
          VStack(alignment: .leading, spacing: 10) {
            if let active {
              Button {
                open(active.id)
              } label: {
                VStack(alignment: .leading, spacing: 5) {
                  HStack(spacing: 6) {
                    Text("Resume Practice")
                    Image(systemName: "arrow.up.right").accessibilityHidden(true)
                  }.lineCaption()
                  Text(libraryTitle(active)).font(.title2.weight(.medium))
                    .lineLimit(textSize.isAccessibilitySize ? nil : 3).fixedSize(
                      horizontal: false, vertical: true)
                  if active.clipOrigin != nil {
                    Text(active.libraryDetail).font(.caption).foregroundStyle(.secondary)
                      .fixedSize(horizontal: false, vertical: true)
                  }
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
              }.buttonStyle(.plain)
            }
            Button {
              importing = true
            } label: {
              Label("Use a clip", systemImage: "waveform.badge.plus")
                .font(.subheadline.weight(.semibold)).padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(.regularMaterial, in: Capsule())
            }.buttonStyle(.borderless)
              .accessibilityHint("Choose an audio file on this iPhone")
          }.lineHeader()
        }
      }
      if !store.practices.isEmpty {
        Section("Saved Practices") {
          if !query.isEmpty && filtered.isEmpty {
            Text("No matching Practices.").foregroundStyle(.secondary)
          }
          ForEach(filtered) { p in
            Button {
              audio.stopPlaying()
              savedID = p.id
            } label: {
              HStack(spacing: 12) {
                if !textSize.isAccessibilitySize {
                  Image(systemName: p.reference == nil ? "text.alignleft" : "waveform")
                    .font(.body.weight(.semibold)).foregroundStyle(Color.accentColor)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 5) {
                  Text(libraryTitle(p)).font(.callout.weight(.semibold)).foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                  Text(p.takeCountLabel + " · " + p.libraryDetail)
                    .font(.caption).foregroundStyle(Color.primary.opacity(0.68)).fixedSize(
                      horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                  .accessibilityHidden(true)
              }.padding(.vertical, 4).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground).opacity(0.85))
            .accessibilityLabel(p.previewAccessibilityLabel(title: libraryTitle(p)))
            .accessibilityHint("Previews this Practice without changing the active one")
            .accessibilityIdentifier(p.previewAccessibilityID)
            .swipeActions { Button("Delete", role: .destructive) { deleteID = p.id } }
            .accessibilityAction(named: "Delete Practice") { deleteID = p.id }
          }
        }
      }
    }
    .studioSurface()
    .listSectionSpacing(.compact)
    .contentMargins(.top, 12, for: .scrollContent)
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

  private var recallButton: some View {
    Button {
      hiddenLineID = hideWords ? nil : store.activeID
    } label: {
      Text(hideWords ? "Show words" : "Hide words")
        .font(.subheadline.weight(.medium)).frame(minWidth: 44, minHeight: 44).contentShape(
          Rectangle())
    }.buttonStyle(.borderless)
  }

  @ViewBuilder private var practicePage: some View {
    if let p = active {
      VStack(spacing: 0) {
        List {
          Section {
            VStack(alignment: .leading, spacing: 6) {
              let byEar = p.isByEar
              if byEar {
                Text("Audio clip").lineCaption()
              } else {
                HStack(spacing: 8) {
                  Text(p.sample ? "Sample line" : "Written line").lineCaption()
                  if !textSize.isAccessibilitySize {
                    Spacer(minLength: 0)
                    recallButton
                  }
                }
              }
              Text(byEar ? "Practice by ear" : hideWords ? "Say the line from memory." : p.title)
                .lineTitle()
                .accessibilityIdentifier("activeLine")
              if !byEar && textSize.isAccessibilitySize { recallButton }
              if byEar {
                if p.clipOrigin != nil {
                  Text(p.title).font(.headline).lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("activeClipName")
                  Text(p.libraryDetail).font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                Text("Listen to the reference, then record your version.").font(.subheadline)
              }
            }.lineHeader()
            if let pending = unsaved, pending.owner != p.id {
              Button("Return to the unsaved Take") { open(pending.owner) }
            }
            if let unsaved, unsaved.owner == p.id {
              Text(
                "Take not saved. Your recording is still available for this session. Free some space and try again."
              )
              Button("Retry saving") { persist(unsaved) }
              Button("Discard unsaved Take", role: .destructive) {
                try? FileManager.default.removeItem(at: unsaved.file)
                self.unsaved = nil
              }
            }
            if let note { Label(note, systemImage: "info.circle").font(.subheadline) }
            let latest = p.completeTakes.last
            let comparison = p.practiceComparison
            if let ref = p.reference, let latest, textSize <= .xLarge {
              let previous = comparison?.0
              PracticeTransport(
                audio: audio, reference: store.url(for: ref),
                latest: (latest.number, store.url(for: latest.file)),
                previous: previous.map { ($0.number, store.url(for: $0.file)) }
              )
              .lineHeader()
            } else {
              if let ref = p.reference, let latest {
                listen(
                  ["reference", "Take \(latest.number)"], [ref, latest.file], prominent: true
                )
                .accessibilityIdentifier("echoPlayBoth")
              }
              if let ref = p.reference {
                listen(["reference"], [ref], prominent: latest == nil)
                if let latest { listen(["Take \(latest.number)"], [latest.file]) }
              }
              if let (previous, latest) = comparison {
                listen(
                  ["Take \(previous.number)", "Take \(latest.number)"],
                  [previous.file, latest.file], prominent: p.reference == nil)
              }
              if p.reference == nil {
                if let latest {
                  listen(["Take \(latest.number)"], [latest.file], prominent: comparison == nil)
                }
                if comparison == nil {
                  Text(
                    latest == nil
                      ? "Record this line twice to hear your Takes back to back."
                      : "Record again to compare your two Takes."
                  ).font(.subheadline).foregroundStyle(Color.primary.opacity(0.75)).lineHeader()
                }
              }
            }
          }
        }
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 10, for: .scrollContent)
        .clipped()
        StudioAction(
          title: requestingMic ? "Opening microphone…" : "Record a Take",
          shortTitle: requestingMic ? "Opening…" : "Record",
          symbol: "mic.fill"
        ) { start(p.id) }
        .accessibilityIdentifier("recordTake")
        .disabled(requestingMic || unsaved != nil)
      }
      .studioSurface()
      .navigationTitle("Practice")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            audio.stopPlaying()
            historyID = p.id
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
      VStack(spacing: 0) {
        ScrollView {
          VStack(spacing: 18) {
            if !textSize.isAccessibilitySize {
              Image(systemName: "waveform").font(.largeTitle).foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            }
            Text("Pick a line first").font(.title2.bold())
            Text("In Library, choose a clip, try the sample or write a line.")
              .foregroundStyle(.secondary)
          }
          .multilineTextAlignment(.center)
          .frame(maxWidth: .infinity)
          .padding()
        }.clipped()
        StudioAction(title: "Go to Library", shortTitle: "Library", symbol: "books.vertical") {
          page = .library
        }
      }
      .studioSurface()
      .navigationTitle("Practice")
    }
  }
  private func listen(_ names: [String], _ filenames: [String], prominent: Bool = false)
    -> some View
  {
    PlaybackRow(
      audio: audio, names: names, urls: filenames.map(store.url(for:)), prominent: prominent)
  }

  private var writePanel: some View {
    let wordCount = draft.split(whereSeparator: \.isWhitespace).count
    let limit = 30
    let excess = wordCount - limit
    return NavigationStack {
      Form {
        Section {
          TextField("A line you want to say", text: $draft, axis: .vertical).lineLimit(2...8)
        } header: {
          Text("Your sentence")
        } footer: {
          if excess > 0 {
            Text(
              excess == 1
                ? "Remove 1 word to use this line."
                : "Remove \(excess) words to use this line."
            )
            .fontWeight(.semibold)
            .foregroundStyle(.primary)
            .accessibilityIdentifier("wordLimitWarning")
          } else {
            Text("Up to \(limit) words. Recording starts only when you tap Record.")
          }
        }
      }.studioSurface().navigationTitle("Write a line").toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { panel = nil } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Use line") {
            do { open(try store.make(title: draft, referenceURL: nil)) } catch {
              self.error = error.localizedDescription
            }
          }.disabled(wordCount == 0 || excess > 0)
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
          let title =
            p.isByEar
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
    .studioSurface()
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
    savedID = nil
    historyID = nil
    page = .practice
    note = nil
    if hiddenLineID != id { hiddenLineID = nil }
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
      if !pending.partial && pending.owner == hiddenLineID { hiddenLineID = nil }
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
  @State private var earlierID: UUID?
  @State private var chosenID: UUID?
  @State private var removal: Take?
  @State private var editingTakes = false
  @State private var issue: String?
  private var current: Practice? { store.practice(practice.id) }
  var body: some View {
    let eligible = current?.completeTakes ?? []
    VStack(spacing: 0) {
      List {
        Section {
          VStack(alignment: .leading, spacing: 6) {
            Text(practice.isByEar ? "Audio clip" : practice.sample ? "Sample line" : "Written line")
              .lineCaption()
            Text(hideTitle ? "Line hidden for recall" : practice.title).lineTitle()
            if practice.isByEar { Text(practice.libraryDetail).font(.caption) }
          }.lineHeader()
          if let ref = practice.reference {
            PlaybackRow(
              audio: audio, names: ["reference"], urls: [store.url(for: ref)], prominent: true)
            if let chosen = eligible.first(where: { $0.id == chosenID }) ?? eligible.last {
              PlaybackRow(
                audio: audio, names: ["reference", "Take \(chosen.number)"],
                urls: [store.url(for: ref), store.url(for: chosen.file)])
              if eligible.count > 1 {
                chooser("Compare with", choices: eligible, selection: $chosenID, fallback: chosen)
                  .listRowBackground(Color.clear)
              }
            }
          }
        }
        if let (first, latest) = current?.historyComparison {
          let earlier = eligible.dropLast().first(where: { $0.id == earlierID }) ?? first
          Section("Compare Takes") {
            PlaybackRow(
              audio: audio, names: ["Take \(earlier.number)", "Take \(latest.number)"],
              urls: [store.url(for: earlier.file), store.url(for: latest.file)])
            if eligible.count > 2 {
              chooser(
                "Earlier Take", choices: Array(eligible.dropLast()), selection: $earlierID,
                fallback: earlier)
            }
          }
        }
        Section("Recorded Takes") {
          if current?.takes.isEmpty != false { Text("No Takes yet.").foregroundStyle(.secondary) }
          ForEach((current?.takes ?? []).reversed()) { take in
            if editingTakes {
              Button(role: .destructive) {
                removal = take
              } label: {
                Label {
                  takeDetails(take)
                } icon: {
                  Image(systemName: "minus.circle")
                }
              }
              .accessibilityLabel(
                take.partial
                  ? "Delete partial Take \(take.number), \(take.createdLabel)"
                  : "Delete Take \(take.number), \(take.createdLabel)"
              )
              .accessibilityIdentifier("edit-take-\(take.number)")
            } else {
              PlaybackRow(
                audio: audio,
                names: [(take.partial ? "partial Take " : "Take ") + String(take.number)],
                urls: [store.url(for: take.file)],
                detail: take.createdLabel
              )
              .accessibilityIdentifier("take-\(take.number)")
              .accessibilityAction(named: "Delete Take \(take.number)") { removal = take }
              .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button(role: .destructive) {
                  removal = take
                } label: {
                  Label("Delete", systemImage: "trash")
                }
              }
            }
          }
        }
      }
      .listSectionSpacing(.compact)
      .contentMargins(.top, 20, for: .scrollContent)
      .scrollContentBackground(.hidden)
      .onDisappear { audio.stopPlaying() }
      .clipped()
      if preview {
        StudioAction(title: "Open in Practice", shortTitle: "Open", symbol: "arrow.right") {
          do { try open() } catch { issue = error.localizedDescription }
        }
      }
    }
    .studioSurface()
    .navigationTitle(preview ? "Saved Practice" : "Take history")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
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
      }.studioSurface().navigationTitle("Settings").toolbar {
        ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
      }
    }
  }
}
