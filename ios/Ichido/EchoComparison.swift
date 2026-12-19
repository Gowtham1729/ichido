import SwiftUI

/// Keep the light behind the line and the transport, including the space
/// reserved for the pinned action above the system tab bar.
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
          let radius = min(area.size.height * 0.74, area.size.width * 1.4)
          RadialGradient(
            colors: [
              dark
                ? Color(red: 0.10, green: 0.22, blue: 0.49)
                : Color(red: 0.65, green: 0.78, blue: 1.0), .clear,
            ],
            center: UnitPoint(x: 0.92, y: 0.03), startRadius: 0, endRadius: radius)
          RadialGradient(
            colors: [
              dark
                ? Color(red: 0.025, green: 0.23, blue: 0.31)
                : Color(red: 0.72, green: 0.98, blue: 1.0), .clear,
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
    font(.subheadline.weight(.semibold)).foregroundStyle(Color.accentColor)
  }

  func lineTitle() -> some View {
    font(.title.weight(.semibold).leading(.tight)).lineLimit(nil).fixedSize(
      horizontal: false, vertical: true
    )
    .accessibilityAddTraits(.isHeader)
  }
}

/// The shorter action is visible only when the full wording will not fit.
/// Keep the full spoken action at every type size.
struct StudioAction: View {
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
  }
}

struct PlaybackRow: View {
  @ObservedObject var audio: PracticeAudio
  let names: [String]
  var urls: [URL] = []
  var prominent = false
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
  private var title: String { action + " " + names.joined(separator: ", then ") }
  private var displayTitle: String { action + " " + names.joined(separator: " → ") }
  private var status: String {
    guard active else { return detail ?? "" }
    if phase == .loading { return "Preparing audio…" }
    let track =
      names.count > 1 ? " · \(audio.index + 1) of \(names.count) · \(names[audio.index])" : ""
    return (phase == .paused ? "Paused" : "Playing") + track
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
      HStack(alignment: .top, spacing: 12) {
        Image(
          systemName: phase == .playing ? "pause.fill" : phase == .loading ? "xmark" : "play.fill"
        )
        .font(.body.weight(.semibold)).dynamicTypeSize(...DynamicTypeSize.xxxLarge).frame(
          width: 44, height: 44
        )
        .foregroundStyle(emphasized ? Color(uiColor: .systemBackground) : .accentColor)
        .background(Color.accentColor.opacity(emphasized ? 1 : 0.12), in: Circle())
        VStack(alignment: .leading, spacing: 4) {
          Text(displayTitle).font(.body.weight(emphasized ? .semibold : .regular).leading(.tight))
            .foregroundStyle(.primary).frame(
              minHeight: status.isEmpty ? 44 : 0)
          if active && phase != .loading {
            TimelineView(.animation(minimumInterval: 0.1, paused: phase == .paused)) { _ in
              let duration = max(audio.length, 0.001)
              let elapsed = min(max(0, audio.position), duration)
              let state = Text(status).font(.footnote.weight(.medium)).foregroundStyle(
                Color.accentColor)
              let time = Text(String(format: "%.1f / %.1f s", elapsed, duration))
                .font(.caption.monospacedDigit()).foregroundStyle(.primary)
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
          } else if !status.isEmpty {
            Text(status).font(.subheadline).foregroundStyle(active ? Color.accentColor : .secondary)
          }
        }.fixedSize(horizontal: false, vertical: true)
      }
      .padding(.vertical, 5)
      .multilineTextAlignment(.leading)
      .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
    .accessibilityValue(status)
    .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
    .listRowBackground(Color.clear)
  }
}
