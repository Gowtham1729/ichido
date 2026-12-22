import SwiftUI

/// The Mac app's look: its system blue on quiet charcoal cards, or white cards in light mode.
/// Every color lives in Assets.xcassets with a light and a dark value, so a change is one edit.
/// - AccentColor: tappable text, icons and the selected tab.
/// - BrandFill: solid buttons with white on top.
/// - StudioBackground and StudioCard: the page and the panels on it.
extension Color {
  static let brandFill = Color("BrandFill")
  static let studioBackground = Color("StudioBackground")
  static let studioCard = Color("StudioCard")
}

/// A standard grouped list on the studio background. Every screen uses it.
struct StudioList<Content: View>: View {
  @ViewBuilder let content: Content

  var body: some View {
    List { Group { content }.listRowBackground(Color.studioCard) }
      .scrollContentBackground(.hidden)
      .background(Color.studioBackground)
  }
}

/// The Mac app's small, spaced-out capital headings.
struct Eyebrow: View {
  let text: String
  init(_ text: String) { self.text = text }

  var body: some View {
    Text(text).textCase(.uppercase).font(.caption.weight(.semibold)).tracking(1.5)
      .foregroundStyle(.secondary)
  }
}

extension View {
  /// One full-width main action pinned to the bottom of a screen.
  func mainAction() -> some View {
    buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.large)
      .tint(.brandFill)
  }
}

/// Record and Stop share one size and place, so the thumb never has to move.
struct RoundAction: View {
  let title: String
  let symbol: String
  let color: Color
  let action: () -> Void
  @Environment(\.isEnabled) private var isEnabled

  var body: some View {
    Button(action: action) {
      VStack(spacing: 8) {
        Image(systemName: symbol)
          .font(.system(size: 32, weight: .semibold))
          .foregroundStyle(.white)
          .frame(width: 84, height: 84)
          .background(color, in: Circle())
          .opacity(isEnabled ? 1 : 0.4)
        Text(title).font(.headline).foregroundStyle(.primary)
          .multilineTextAlignment(.center)
      }
      .padding(.top, 12).padding(.bottom, 8)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(title)
    .accessibilityAddTraits(.isButton)
    .accessibilityAction(.default, action)
  }
}

/// A list section under an Eyebrow heading.
struct StudioSection<Content: View>: View {
  let title: String
  let content: Content
  init(_ title: String, @ViewBuilder content: () -> Content) {
    self.title = title
    self.content = content()
  }

  var body: some View {
    Section {
      content
    } header: {
      Eyebrow(title)
    }
  }
}

/// A plain blue symbol in front of a row, as in the Mac sidebar.
struct RowIcon: View {
  let symbol: String

  var body: some View {
    Image(systemName: symbol)
      .font(.body.weight(.medium))
      .foregroundStyle(Color.accentColor)
      .frame(width: 28)
      .accessibilityHidden(true)
  }
}
