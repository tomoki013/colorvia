import SwiftUI

struct RootView: View {
  @Environment(AppState.self) private var appState

  var body: some View {
    Group {
      if appState.isLoading {
        LaunchView()
      } else if appState.hasCompletedOnboarding {
        HomeView()
      } else {
        OnboardingView()
      }
    }
    .animation(.easeInOut(duration: 0.35), value: appState.hasCompletedOnboarding)
    // Loading and saving failures: without this a visit that could not be
    // written looked saved until the next launch.
    .alert(
      Text(verbatim: "Colorvia"),
      isPresented: Binding(
        get: { appState.lastError != nil },
        set: { if !$0 { appState.lastError = nil } }
      )
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(appState.lastError ?? "")
    }
  }
}

private struct LaunchView: View {
  var body: some View {
    ZStack {
      ColorviaTheme.background.ignoresSafeArea()
      Text("Colorvia")
        .font(ColorviaTheme.logoFont(size: 42))
        .foregroundStyle(ColorviaTheme.ink)
    }
  }
}
