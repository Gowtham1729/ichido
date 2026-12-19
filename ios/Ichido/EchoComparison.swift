import SwiftUI

extension View {
  func studioSurface() -> some View {
    scrollContentBackground(.hidden)
      .background {
        LinearGradient(
          colors: [.accentColor.opacity(0.13), .clear],
          startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .background(Color(uiColor: .systemGroupedBackground)).ignoresSafeArea()
      }
  }

  func lineCard() -> some View {
    foregroundStyle(.white).tint(.white)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.vertical, 8)
      .listRowBackground(
        ZStack(alignment: .bottomTrailing) {
          LinearGradient(
            colors: [
              Color(red: 0.045, green: 0.12, blue: 0.32),
              Color(red: 0.09, green: 0.33, blue: 0.68),
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
          ForEach(0..<5) { i in
            Circle().stroke(.cyan.opacity(0.15), lineWidth: 1.5)
              .frame(width: CGFloat(120 + i * 24)).offset(x: 80, y: 90)
          }
        }.clipped().accessibilityHidden(true))
  }
}

struct PlaybackRow: View {
  @ObservedObject var audio: PracticeAudio
  let names: [String]
  var urls: [URL] = []
  var detail: String? = nil
  var prepare: (() -> Void)? = nil

  private var active: Bool { audio.phase != .idle && audio.playlist == urls }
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
        .font(.body.bold()).frame(width: 44, height: 44)
        .foregroundStyle(active ? Color(uiColor: .systemBackground) : .accentColor)
        .background(Color.accentColor.opacity(active ? 1 : 0.12), in: Circle())
        VStack(alignment: .leading, spacing: 4) {
          Text(title).font(.headline).foregroundStyle(.primary).frame(
            minHeight: status.isEmpty ? 44 : 0)
          if active && phase != .loading {
            TimelineView(.animation(minimumInterval: 0.1, paused: phase == .paused)) { _ in
              let duration = max(audio.length, 0.001)
              let elapsed = min(max(0, audio.position), duration)
              let state = Text(status).font(.subheadline).foregroundStyle(Color.accentColor)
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
      .multilineTextAlignment(.leading)
      .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(title)
    .accessibilityValue(status)
  }
}
