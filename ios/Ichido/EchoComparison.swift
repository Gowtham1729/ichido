import SwiftUI

/// Concentrate the blue behind the sentence and fade to a quiet base for playback.
private struct StudioBackground: View {
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    let dark = scheme == .dark
    ZStack {
      dark
        ? Color(red: 0.025, green: 0.046, blue: 0.093)
        : Color(red: 0.956, green: 0.973, blue: 0.997)
      if !reduceTransparency {
        GeometryReader { area in
          let radius = min(area.size.height * 0.55, area.size.width * 1.07, 432)
          RadialGradient(
            colors: [
              dark
                ? Color(red: 0.10, green: 0.22, blue: 0.49)
                : Color(red: 0.72, green: 0.83, blue: 1.0), .clear,
            ],
            center: UnitPoint(x: 0.92, y: 0.03), startRadius: 0, endRadius: radius)
          RadialGradient(
            colors: [
              dark
                ? Color(red: 0.025, green: 0.23, blue: 0.31)
                : Color(red: 0.78, green: 0.95, blue: 0.99), .clear,
            ],
            center: UnitPoint(x: 0.02, y: 0.04), startRadius: 0, endRadius: radius * 0.8)
        }
      }
    }.ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
  }
}

extension View {
  func studioSurface() -> some View {
    scrollContentBackground(.hidden).background { StudioBackground() }
  }

  func lineHeader() -> some View {
    frame(maxWidth: .infinity, alignment: .leading)
      .listRowBackground(Color.clear)
      .listRowSeparator(.hidden)
      .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 8, trailing: 8))
  }

  func lineCaption() -> some View {
    font(.footnote.weight(.semibold)).tracking(0.25).foregroundStyle(Color.accentColor)
  }

  @ViewBuilder
  func playerLeading(spacing: CGFloat = 0) -> some View {
    if #available(iOS 26, *) {
      lineHeight(.tight).lineSpacing(spacing)
    } else {
      self
    }
  }

  func lineTitle() -> some View {
    font(.title.weight(.medium)).tracking(-0.4).lineLimit(nil).fixedSize(
      horizontal: false, vertical: true
    )
    .playerLeading(spacing: 6)
    .accessibilityAddTraits(.isHeader)
  }
}

/// The shorter action is visible only when the full wording will not fit.
/// Keep the full spoken action at every type size.
struct StudioAction: View {
  @Environment(\.dynamicTypeSize) private var textSize
  let title: String
  let shortTitle: String
  let symbol: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      ViewThatFits(in: .horizontal) {
        Label(title, systemImage: symbol).fixedSize()
        Text(title).fixedSize()
        Text(shortTitle).fixedSize(horizontal: false, vertical: true)
      }
      .font(.headline)
      .padding(.horizontal, 24).padding(.vertical, 6)
      .frame(minWidth: 188, minHeight: 52)
      .foregroundStyle(.white)
      .background(Color(red: 0.045, green: 0.275, blue: 0.65), in: Capsule())
      // Keep the full action row tappable around the smaller visible capsule.
      .padding(.vertical, 6)
      .frame(maxWidth: .infinity)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
    .padding(.horizontal, 12)
    .padding(.bottom, textSize.isAccessibilitySize ? 8 : 16)
  }
}

struct PlaybackRow: View {
  @Environment(\.dynamicTypeSize) private var textSize
  @ObservedObject var audio: PracticeAudio
  let names: [String]
  var urls: [URL] = []
  var prominent = false
  enum Presentation {
    case row
    case comparison
    case shortcut(symbol: String)
  }
  var presentation: Presentation = .row
  var detail: String? = nil
  var prepare: (() -> Void)? = nil

  private var active: Bool { audio.phase != .idle && audio.playlist == urls }
  private var emphasized: Bool { active || (prominent && audio.phase == .idle) }
  private var phase: PracticeAudio.Phase { active ? audio.phase : .idle }
  private var action: String {
    switch phase {
    case .idle: "Play"
    case .loading: "Cancel loading"
    case .playing: "Pause"
    case .paused: "Resume"
    }
  }
  private var sequence: String { names.joined(separator: ", then ") }
  private var title: String { action + " " + sequence }
  // Voice Control accepts the visible wording as well as the complete spoken sequence.
  private var inputLabels: [Text] {
    switch presentation {
    case .comparison: [Text(action + " comparison"), Text(title)]
    case .shortcut: [Text(displayName), Text(title)]
    case .row: [Text(title), Text(displayName)]
    }
  }
  // A Take number should follow its noun even when the control wraps.
  private var printedSequence: String {
    sequence.replacingOccurrences(of: "Take ", with: "Take\u{00A0}")
  }
  private var displayTitle: String {
    active || prominent ? action + " " + printedSequence : displayName
  }
  private var displayName: String {
    printedSequence.prefix(1).uppercased() + printedSequence.dropFirst()
  }
  private var transportSymbol: String {
    phase == .playing ? "pause.fill" : phase == .loading ? "xmark" : "play.fill"
  }
  private var status: String {
    active ? PlaybackProgress.status(audio) : detail ?? ""
  }

  private var transportIcon: some View {
    Image(systemName: transportSymbol)
      .font(prominent || active ? .title2.weight(.semibold) : .body.weight(.semibold))
      .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
      .foregroundStyle(Color.accentColor)
      .frame(width: 56, height: prominent || active ? 56 : 44)
      .background {
        if prominent || active {
          Circle().fill(Color.accentColor.opacity(emphasized ? 0.14 : 0.07))
            .frame(width: 48, height: 48)
        }
      }
      .accessibilityHidden(true)
  }

  var body: some View {
    Button {
      if active {
        audio.toggle()
      } else if let prepare {
        prepare()
      } else {
        audio.play(urls, names: names)
      }
    } label: {
      switch presentation {
      case .comparison:
        HStack(spacing: 16) {
          transportIcon
          VStack(alignment: .leading, spacing: 3) {
            Text(action + " comparison").font(.title3.weight(.semibold))
            Text(displayName).font(.subheadline.weight(.medium))
              .foregroundStyle(Color.primary.opacity(0.76))
          }
          .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
        .contentShape(Rectangle())
      case .shortcut(let symbol):
        VStack(spacing: 6) {
          Image(systemName: active ? transportSymbol : symbol)
            .font(.title3.weight(.medium))
            .frame(width: 38, height: 38)
            .foregroundStyle(active ? Color(uiColor: .systemBackground) : Color.accentColor)
            .background(active ? Color.accentColor : .clear, in: Circle())
            .accessibilityHidden(true)
          Text(displayName).font(.footnote.weight(.semibold)).multilineTextAlignment(.center)
            .playerLeading(spacing: 1)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 3)
        .frame(maxWidth: .infinity, minHeight: 80, alignment: .top)
        .contentShape(Rectangle())
      case .row:
        let largeText = textSize.isAccessibilitySize
        let showProgress = active && phase != .loading
        // Give the full sequence the width of the row at accessibility sizes.
        let separateOrder = largeText && names.count > 1 && (active || prominent)
        VStack(alignment: .leading, spacing: 6) {
          HStack(spacing: 14) {
            transportIcon
            VStack(alignment: .leading, spacing: 6) {
              Text(separateOrder ? action : displayTitle)
                .font(emphasized ? .headline : .body.weight(.medium))
                .foregroundStyle(.primary)
              if showProgress {
                if !largeText { PlaybackProgress(audio: audio) }
              } else if !status.isEmpty {
                Text(status).font(.footnote)
                  .foregroundStyle(active ? Color.accentColor : Color.primary.opacity(0.7))
              }
            }.fixedSize(horizontal: false, vertical: true)
          }
          if separateOrder {
            Text(displayName).font(.subheadline.weight(.medium))
              .fixedSize(horizontal: false, vertical: true)
          }
          if largeText && showProgress { PlaybackProgress(audio: audio) }
        }
        .playerLeading()
        .padding(.vertical, prominent || active ? 10 : 5)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
      }
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
    .accessibilityValue(status)
    .accessibilityInputLabels(inputLabels)
    .accessibilityAddTraits(active ? .isSelected : [])
    .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
    .listRowBackground(Color.clear)
    .listRowSeparator(.hidden)
  }
}

private struct PlaybackProgress: View {
  @Environment(\.dynamicTypeSize) private var textSize
  @ObservedObject var audio: PracticeAudio

  static func status(_ audio: PracticeAudio, stackClip: Bool = false) -> String {
    if audio.phase == .loading { return "Preparing audio…" }
    guard audio.phase != .idle else { return "" }
    let count = audio.playlist.count
    let part = count > 1 ? " · \(audio.index + 1) of \(count)" : ""
    let separator = stackClip ? "\n" : " · "
    let track =
      audio.currentClipName.map { separator + $0.prefix(1).uppercased() + $0.dropFirst() } ?? ""
    return (audio.phase == .paused ? "Paused" : "Playing") + part + track
  }

  var body: some View {
    let status = Self.status(audio, stackClip: textSize.isAccessibilitySize)
    VStack(spacing: 8) {
      TimelineView(.animation(minimumInterval: 0.1, paused: audio.phase == .paused)) { _ in
        let duration = max(audio.length, 0.001)
        let elapsed = min(max(0, audio.position), duration)
        let metadata: Font = textSize.isAccessibilitySize ? .caption2 : .footnote
        let state = Text(status).font(metadata.weight(.medium)).foregroundStyle(
          Color.accentColor)
        let time = Text(String(format: "%.1f / %.1f s", elapsed, duration))
          .font(metadata.monospacedDigit()).foregroundStyle(.primary)
        ViewThatFits(in: .horizontal) {
          HStack {
            state.fixedSize()
            Spacer()
            time.fixedSize()
          }
          VStack(alignment: .leading, spacing: 2) {
            state
            time
          }
        }
        ProgressView(value: elapsed, total: duration)
      }
    }
  }
}

/// The whole group has one timeline. Starting or pausing a clip must not move
/// any of the buttons under a finger or remove the name of the selected clip.
struct PracticeTransport: View {
  @ObservedObject var audio: PracticeAudio
  let reference: URL
  let latest: (number: Int, url: URL)
  let previous: (number: Int, url: URL)?
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  private var playingHere: Bool {
    guard audio.phase != .idle, let first = audio.playlist.first else { return false }
    return first == reference || first == latest.url || first == previous?.url
  }

  private var groupColor: Color {
    if reduceTransparency { return Color(uiColor: .secondarySystemGroupedBackground) }
    return .white.opacity(scheme == .dark ? 0.085 : 0.6)
  }

  var body: some View {
    let take = "Take \(latest.number)"
    VStack(spacing: 14) {
      PlaybackRow(
        audio: audio, names: ["reference", take], urls: [reference, latest.url],
        prominent: true, presentation: .comparison
      )
      .accessibilityIdentifier("echoPlayBoth")
      HStack(alignment: .top, spacing: 4) {
        PlaybackRow(
          audio: audio, names: ["reference"], urls: [reference],
          presentation: .shortcut(symbol: "waveform"))
        PlaybackRow(
          audio: audio, names: [take], urls: [latest.url],
          presentation: .shortcut(symbol: "person.wave.2"))
        if let previous {
          PlaybackRow(
            audio: audio, names: ["Take \(previous.number)", take],
            urls: [previous.url, latest.url],
            presentation: .shortcut(symbol: "play.square.stack"))
        }
      }
      .padding(6)
      .background(groupColor, in: RoundedRectangle(cornerRadius: 24))
      if playingHere {
        if audio.phase == .loading {
          Text("Preparing audio…").font(.footnote)
        } else {
          PlaybackProgress(audio: audio).padding(.horizontal, 4)
        }
      }
    }
  }
}
