import SwiftUI

/// The two players are the comparison. These markers identify the recordings;
/// they are not a waveform, timing graph, or assessment.
struct EchoComparison: View {
  let hasReference: Bool
  let latestTakeNumber: Int?
  let playBoth: () -> Void

  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      if hasReference, let latestTakeNumber {
        Button(action: playBoth) {
          Label("Play both in order", systemImage: "play.fill")
            .font(.body.weight(.semibold))
            .frame(minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.borderless)
        .accessibilityIdentifier("echoPlayBoth")
        .accessibilityHint("Plays the reference, then Take \(latestTakeNumber).")
      }
      track(
        title: "Reference",
        detail: hasReference
          ? (latestTakeNumber == nil ? "Ready to listen" : "Plays first")
          : "No reference attached",
        filled: false, id: "echoReference")
      track(
        title: latestTakeNumber.map { "Latest Take \($0)" } ?? "Your Take",
        detail: latestTakeNumber == nil
          ? "No complete Take yet" : (hasReference ? "Plays second" : "Ready to listen"),
        filled: latestTakeNumber != nil, id: "echoLatestTake")
    }
    .padding(.vertical, 4)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("echoComparison")
  }

  private func track(title: String, detail: String, filled: Bool, id: String) -> some View {
    let tile = RoundedRectangle(cornerRadius: 12)
    let foreground: Color = filled ? (colorScheme == .dark ? .black : .white) : .primary

    return HStack(alignment: .firstTextBaseline, spacing: 10) {
      Image(systemName: "speaker.wave.2")
        .font(.body)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text(title).font(.body.weight(.semibold))
        Text(detail).font(.subheadline)
          .foregroundStyle(filled ? foreground : Color.secondary)
      }
      .fixedSize(horizontal: false, vertical: true)
    }
    .foregroundStyle(foreground)
    .padding(.horizontal, 14)
    .padding(.vertical, 8)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background {
      if filled {
        tile.fill(Color.accentColor)
      } else {
        tile.strokeBorder(Color.secondary, lineWidth: 1)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier(id)
  }
}
