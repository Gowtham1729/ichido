import AVFoundation
import SwiftUI

enum ClipSource: Identifiable {
    case sample
    case file(URL)

    var id: String {
        switch self {
        case .sample: "sample"
        case let .file(url): url.absoluteString
        }
    }
}

struct ClipPicker: View {
    static let sampleLine = "The review can move to Friday."
    static let audioOnlyTitlePrefix = "Practice by ear · "

    @ObservedObject var audio: PracticeAudio
    @ObservedObject var store: PracticeStore
    let source: ClipSource
    let onOpen: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var sourceURL: URL?
    @State private var scopedURL: URL?
    @State private var sampleDraft: URL?
    @State private var duration = 0.0
    @State private var start = 0.0
    @State private var peaks: [Double] = []
    @State private var end = 0.0
    @State private var problem: String?
    @State private var ready = false
    @State private var saving = false

    private var isSample: Bool {
        if case .sample = source { return true }
        return false
    }

    private var savedSample: Practice? {
        isSample ? store.practices.first(where: { $0.sample }) : nil
    }

    private var rangeProblem: String? {
        if end <= start { return "Move the end after the start." }
        if end - start < PracticeAudio.minimumDuration {
            return "Choose at least a quarter of a second."
        }
        if end - start > PracticeAudio.maximumDuration + 0.0001 {
            return "Choose 30 seconds or less. The clip won’t be shortened automatically."
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            List {
                if isSample { sampleIntro }
                if ready || savedSample != nil {
                    if !isSample { trimSection }
                    previewSection
                } else if problem == nil {
                    ProgressView(isSample ? "Preparing the sample…" : "Opening the clip…")
                }

                if let message = problem ?? audio.issue {
                    Section {
                        Label(message, systemImage: "exclamationmark.circle")
                            .foregroundStyle(.primary)
                    }
                }
            }
            .navigationTitle(isSample ? "Try a sample" : "Pick a line")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.disabled(saving)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: confirm) {
                    if saving {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 32)
                            .accessibilityLabel("Saving practice")
                    } else {
                        Text(isSample ? (savedSample == nil ? "Practise" : "Open in Practice") : "Practise by ear")
                            .frame(maxWidth: .infinity, minHeight: 32)
                    }
                }
                .buttonStyle(.borderedProminent).tint(Color(red:0.02, green:0.34, blue:0.67)).foregroundStyle(.white)
                .accessibilityIdentifier("confirmClip")
                .disabled(saving || (savedSample == nil && (!ready || rangeProblem != nil)))
                .padding()
                .background(.bar)
            }
        }
        .interactiveDismissDisabled(saving)
        .task { await load() }
        .onDisappear(perform: finish)
    }

    private var sampleIntro: some View {
        Section("Line included with the sample") {
            VStack(alignment: .leading, spacing: 8) {
                Text(Self.sampleLine).font(.title2.weight(.semibold))
                Text("Included with the app · Synthetic voice.")
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 6)
        }
    }

    private var trimSection: some View {
        Section {
            if !peaks.isEmpty {
                waveform
                    .accessibilityHidden(true)
            }
            boundary("Start", value: $start)
            boundary("End", value: $end)
        } header: {
            Text("Trim the clip")
        } footer: {
            if let rangeProblem {
                Label(rangeProblem, systemImage: "exclamationmark.circle")
                    .foregroundStyle(.red)
            } else {
                Text(seconds(end - start) + " selected")
                    .monospacedDigit()
            }
        }
        .disabled(saving)
    }

    private var waveform: some View {
        Canvas { context, size in
            let step = size.width / Double(peaks.count)
            for (index, peak) in peaks.enumerated() {
                let time = (Double(index) + 0.5) * duration / Double(peaks.count)
                let height = max(2, size.height * peak)
                let bar = CGRect(
                    x: step * Double(index),
                    y: (size.height - height) / 2,
                    width: max(1, step * 0.6),
                    height: height
                )
                let selected = time >= start && time <= end
                context.fill(
                    Path(roundedRect: bar, cornerRadius: 1),
                    with: .color(selected ? .accentColor : .secondary.opacity(0.55))
                )
            }
        }
        .frame(height: 40)
    }

    private func boundary(_ name: String, value: Binding<Double>) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Stepper(value: value, in: 0...duration, step: 0.1) {
                VStack(alignment: .leading) {
                    Text(name)
                    Text(seconds(value.wrappedValue))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            Slider(value: value, in: 0...duration) { Text(name) }
                .accessibilityLabel(name + " position")
                .accessibilityValue(seconds(value.wrappedValue))
        }
        .onChange(of: value.wrappedValue) { _, _ in
            audio.stopPlaying()
            problem = nil
        }
    }

    private var previewSection: some View {
        Section {
            Button {
                if audio.isPlaying {
                    audio.stopPlaying()
                } else if let reference = savedSample?.reference {
                    audio.play([store.url(for: reference)])
                } else if let sourceURL {
                    audio.preview(sourceURL, start: start, end: end)
                }
            } label: {
                Label(
                    audio.isPlaying ? "Stop preview" : (isSample ? "Play sample" : "Play selection"),
                    systemImage: audio.isPlaying ? "stop.fill" : "play.fill"
                )
            }
            .disabled(saving || (savedSample == nil && rangeProblem != nil))
            .accessibilityIdentifier("previewClip")
        } footer: {
            if !isSample {
                Text("Listen and repeat without typing. Only this selection will be saved.")
            }
        }
    }

    private func load() async {
        audio.issue = nil
        if savedSample != nil { return }
        do {
            let url: URL
            switch source {
            case .sample:
                url = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString + ".caf")
                sampleDraft = url
                do {
                    try await audio.prepareSample(to: url)
                    try Task.checkCancellation()
                } catch {
                    try? FileManager.default.removeItem(at: url)
                    throw error
                }
            case .file(let file):
                url = file
                if url.startAccessingSecurityScopedResource() { scopedURL = url }
            }
            let seconds = try await PracticeAudio.duration(url)
            try Task.checkCancellation()
            guard seconds.isFinite, seconds > 0 else { throw CocoaError(.fileReadCorruptFile) }
            duration = seconds
            end = seconds
            sourceURL = url
            ready = true

            // The trim and preview controls are usable before the optional visual loads.
            if !isSample {
                let waveformTask = Task.detached(priority: .utility) {
                    Self.readPeaks(url)
                }
                let values = await withTaskCancellationHandler {
                    await waveformTask.value
                } onCancel: {
                    waveformTask.cancel()
                }
                if !Task.isCancelled { peaks = values }
            }
        } catch is CancellationError {
            return
        } catch {
            problem = isSample
                ? "The sample couldn’t play on this device. Cancel to choose a clip instead."
                : "This clip couldn’t be opened. If it’s stored in iCloud, download it in Files first. Or cancel and choose another audio file."
        }
    }

    private func confirm() {
        if let savedSample {
            audio.stopPlaying()
            onOpen(savedSample.id)
            dismiss()
            return
        }
        guard let sourceURL, rangeProblem == nil, !saving else { return }
        saving = true
        audio.stopPlaying()
        problem = nil

        Task {
            defer { saving = false }
            do {
                let id: UUID
                if isSample {
                    id = try store.make(title: Self.sampleLine, referenceURL: sourceURL, sample: true)
                } else {
                    let excerpt = FileManager.default.temporaryDirectory
                        .appendingPathComponent(UUID().uuidString + ".m4a")
                    defer { try? FileManager.default.removeItem(at: excerpt) }
                    try await PracticeAudio.exportSegment(from: sourceURL, start: start, end: end, to: excerpt)
                    let title = Self.audioOnlyTitlePrefix + seconds(start) + "–" + seconds(end)
                    id = try store.make(title: title, referenceURL: excerpt)
                }
                onOpen(id)
                dismiss()
            } catch {
                problem = "The selection couldn’t be saved. Try again or cancel to choose another clip."
            }
        }
    }

    private func finish() {
        audio.stopPlaying()
        scopedURL?.stopAccessingSecurityScopedResource()
        scopedURL = nil
        if let sampleDraft {
            try? FileManager.default.removeItem(at: sampleDraft)
        }
    }

    // Sample a small window per bar. Decoding is bounded even for very long source files.
    private nonisolated static func readPeaks(_ url: URL) -> [Double] {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard
            let file = try? AVAudioFile(forReading: url),
            file.length > 0,
            let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 512)
        else { return [] }

        let length = file.length
        let bars = 72
        var peaks: [Double] = []
        for bar in 0..<bars {
            if Task.isCancelled { return [] }
            let fraction = (Double(bar) + 0.5) / Double(bars)
            file.framePosition = min(length - 1, AVAudioFramePosition(Double(length) * fraction))
            guard (try? file.read(into: buffer)) != nil, let channels = buffer.floatChannelData else {
                return []
            }
            var peak: Float = 0
            for channel in 0..<Int(buffer.format.channelCount) {
                for frame in 0..<Int(buffer.frameLength) {
                    peak = max(peak, abs(channels[channel][frame]))
                }
            }
            peaks.append(peak.isFinite ? Double(peak) : 0)
        }
        let maxPeak = max(0.08, peaks.max() ?? 0)
        return peaks.map { min(1, $0 / maxPeak) }
    }

    private func seconds(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1))) + " s"
    }
}
