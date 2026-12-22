import SwiftUI

/// One listening choice in a list. Tap to play, tap again to pause or resume.
/// The second line turns into playback status, so rows below never move.
struct PlaybackRow: View {
  @ObservedObject var audio: PracticeAudio
  let title: String
  let detail: String
  /// What plays, in order. VoiceOver reads the sequence in full.
  let names: [String]
  let urls: [URL]
  var prepare: (() -> Void)? = nil

  private var active: Bool { audio.phase != .idle && audio.playlist == urls }
  private var phase: PracticeAudio.Phase { active ? audio.phase : .idle }
  private var playing: Bool { phase == .playing || phase == .paused }
  private var action: String {
    switch phase {
    case .idle: "Play"
    case .loading: "Cancel loading"
    case .playing: "Pause"
    case .paused: "Resume"
    }
  }
  private var symbol: String {
    switch phase {
    case .idle, .paused: "play.fill"
    case .loading: "xmark"
    case .playing: "pause.fill"
    }
  }
  private var spokenTitle: String { action + " " + names.joined(separator: ", then ") }

  private var status: String {
    switch phase {
    case .idle: return detail
    case .loading: return "Preparing audio…"
    case .playing, .paused:
      let state = phase == .paused ? "Paused" : "Playing"
      guard urls.count > 1, let clip = audio.currentClipName else { return state }
      return state + " · " + clip.prefix(1).uppercased() + clip.dropFirst()
    }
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
      HStack(spacing: 14) {
        Image(systemName: symbol)
          .font(.system(size: 16, weight: .semibold))
          .foregroundStyle(active ? .white : Color.accentColor)
          .frame(width: 40, height: 40)
          .background(active ? Color.brandFill : Color.accentColor.opacity(0.14), in: Circle())
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 2) {
          Text(title).font(.body).foregroundStyle(.primary)
          HStack {
            Text(status)
              .foregroundStyle(
                active ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.secondary))
            if playing {
              Spacer(minLength: 8)
              PlaybackTime(audio: audio)
            }
          }
          .font(.subheadline)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .overlay(alignment: .bottom) {
        if playing { PlaybackBar(audio: audio).padding(.leading, 54).offset(y: 8) }
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(spokenTitle)
    .accessibilityValue(status)
    .accessibilityInputLabels([Text(spokenTitle), Text(title)])
    .accessibilityAddTraits(active ? .isSelected : [])
  }
}

private struct PlaybackTime: View {
  @ObservedObject var audio: PracticeAudio

  var body: some View {
    TimelineView(.animation(minimumInterval: 0.1, paused: audio.phase == .paused)) { _ in
      Text(String(format: "%.1f / %.1f s", min(audio.position, audio.length), audio.length))
        .monospacedDigit().foregroundStyle(.secondary)
    }
  }
}

private struct PlaybackBar: View {
  @ObservedObject var audio: PracticeAudio

  var body: some View {
    TimelineView(.animation(minimumInterval: 0.1, paused: audio.phase == .paused)) { _ in
      let length = max(audio.length, 0.001)
      ProgressView(value: min(max(0, audio.position), length), total: length)
    }
  }
}
