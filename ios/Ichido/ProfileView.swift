import SwiftUI

struct ProfileView: View {
  @ObservedObject var store: PracticeStore

  var body: some View {
    let takes = store.practices.flatMap(\.takes)
    StudioList {
      StudioSection("Your practice") {
        LabeledContent("Practices", value: store.practices.count, format: .number)
        LabeledContent("Takes recorded", value: takes.count, format: .number)
        if let last = takes.map(\.created).max() {
          LabeledContent("Last Take") { Text(last, format: .dateTime.day().month().year()) }
        }
      }
      Section {
        NavigationLink {
          SettingsView()
        } label: {
          Label {
            Text("Settings")
          } icon: {
            RowIcon(symbol: "gearshape")
          }
        }
        NavigationLink {
          ScrollView { HowItWorks().padding(24) }
            .background(Color.studioBackground)
            .navigationTitle("How Ichido works")
            .navigationBarTitleDisplayMode(.inline)
        } label: {
          Label {
            Text("How Ichido works")
          } icon: {
            RowIcon(symbol: "questionmark.circle")
          }
        }
      } footer: {
        Text("No account needed. Everything stays on this iPhone.")
      }
    }
    .navigationTitle("Profile")
  }
}

struct SettingsView: View {
  private static var license: String {
    guard let url = Bundle.main.url(forResource: "SampleCredits", withExtension: "txt"),
      let text = try? String(contentsOf: url, encoding: .utf8)
    else {
      return "License information is unavailable."
    }
    return text
  }
  private static var version: String {
    let info = Bundle.main.infoDictionary
    let number = info?["CFBundleShortVersionString"] as? String ?? "?"
    let build = info?["CFBundleVersion"] as? String ?? "?"
    return "\(number) (\(build))"
  }

  var body: some View {
    StudioList {
      Section {
        Label {
          Text("Your data stays on this iPhone")
        } icon: {
          RowIcon(symbol: "lock")
        }
      } header: {
        Eyebrow("Privacy")
      } footer: {
        Text(
          "There’s no account or cloud sync. Swipe left on a Practice or a Take to delete it.")
      }
      Section {
        NavigationLink("Sample license") {
          ScrollView {
            Text(Self.license).font(.footnote).frame(maxWidth: .infinity, alignment: .leading)
              .padding()
          }
          .background(Color.studioBackground)
          .navigationTitle("Sample license")
          .navigationBarTitleDisplayMode(.inline)
        }
        LabeledContent("Version", value: Self.version)
      } header: {
        Eyebrow("About")
      } footer: {
        Text("The sample line is spoken by a synthetic English voice from CMU Flite.")
      }
    }
    .navigationTitle("Settings")
  }
}

/// The three ideas a new person needs. Shown once at first launch and again from Profile.
struct HowItWorks: View {
  var body: some View {
    VStack(alignment: .leading, spacing: 28) {
      row(
        "text.quote", "A Practice is one line",
        "Pick a sentence you want to say well. Use an audio clip, try the sample or write your own."
      )
      row(
        "mic.fill", "A Take is one recording",
        "Tap the big record button and say the line. Record as many Takes as you like.")
      row(
        "play.circle.fill", "Listen and compare",
        "Play the original, then your Take. Hear what changed and try again.")
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private func row(_ symbol: String, _ title: String, _ text: String) -> some View {
    HStack(alignment: .top, spacing: 16) {
      Image(systemName: symbol).font(.title).foregroundStyle(Color.accentColor)
        .frame(width: 44).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.headline)
        Text(text).font(.subheadline).foregroundStyle(.secondary)
      }
      .fixedSize(horizontal: false, vertical: true)
    }
    .accessibilityElement(children: .combine)
  }
}

struct WelcomeView: View {
  let onContinue: () -> Void

  var body: some View {
    ScrollView {
      VStack(spacing: 44) {
        Text("Welcome to Ichido").font(.largeTitle.bold()).multilineTextAlignment(.center)
          .accessibilityAddTraits(.isHeader)
        HowItWorks()
      }
      .padding(.horizontal, 28).padding(.top, 72).padding(.bottom, 24)
    }
    .safeAreaInset(edge: .bottom) {
      VStack(spacing: 14) {
        Text("Everything stays on this iPhone.").font(.footnote).foregroundStyle(.secondary)
        Button(action: onContinue) {
          Text("Continue").fontWeight(.semibold).frame(maxWidth: .infinity)
        }
        .mainAction()
      }
      .padding(.horizontal, 24).padding(.vertical, 12)
      .background(Color.studioBackground)
    }
    .background(Color.studioBackground)
  }
}
