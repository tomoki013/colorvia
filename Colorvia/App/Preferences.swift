import SwiftUI

enum PreferenceKeys {
  static let onboardingCompleted = "onboarding.completed"
  static let appearance = "appearance"
  static let mapColor = "mapColor"
  static let lastKnownAdFree = "ads.lastKnownAdFree"
}

enum MapColorPreference: String, Codable, CaseIterable, Sendable {
  case teal
  case ocean
  case coral
  case amber
  // Supporter colours, unlocked by the Remove Ads purchase.
  case lavender
  case rose
  case forest
  case indigo

  var isPremium: Bool {
    switch self {
    case .teal, .ocean, .coral, .amber: false
    case .lavender, .rose, .forest, .indigo: true
    }
  }

  var localizedName: String {
    switch self {
    case .teal: L10n.text("settings.map_color.teal")
    case .ocean: L10n.text("settings.map_color.ocean")
    case .coral: L10n.text("settings.map_color.coral")
    case .amber: L10n.text("settings.map_color.amber")
    case .lavender: L10n.text("settings.map_color.lavender")
    case .rose: L10n.text("settings.map_color.rose")
    case .forest: L10n.text("settings.map_color.forest")
    case .indigo: L10n.text("settings.map_color.indigo")
    }
  }

  var color: Color {
    switch self {
    case .teal:
      ColorviaTheme.accent
    case .ocean:
      Self.adaptive(light: (0.20, 0.49, 0.76), dark: (0.34, 0.65, 0.91))
    case .coral:
      Self.adaptive(light: (0.82, 0.32, 0.29), dark: (0.94, 0.48, 0.43))
    case .amber:
      Self.adaptive(light: (0.78, 0.49, 0.08), dark: (0.95, 0.68, 0.24))
    case .lavender:
      Self.adaptive(light: (0.53, 0.44, 0.78), dark: (0.70, 0.62, 0.94))
    case .rose:
      Self.adaptive(light: (0.80, 0.33, 0.52), dark: (0.95, 0.53, 0.68))
    case .forest:
      Self.adaptive(light: (0.22, 0.52, 0.30), dark: (0.42, 0.74, 0.48))
    case .indigo:
      Self.adaptive(light: (0.27, 0.31, 0.68), dark: (0.52, 0.57, 0.95))
    }
  }

  private static func adaptive(
    light: (Double, Double, Double),
    dark: (Double, Double, Double)
  ) -> Color {
    Color(
      uiColor: UIColor { traits in
        let rgb = traits.userInterfaceStyle == .dark ? dark : light
        return UIColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: 1)
      })
  }
}

enum AppearancePreference: String, Codable, CaseIterable, Sendable {
  case system
  case light
  case dark

  var colorScheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }

  var localizedName: String {
    switch self {
    case .system: L10n.text("settings.appearance.system")
    case .light: L10n.text("settings.appearance.light")
    case .dark: L10n.text("settings.appearance.dark")
    }
  }
}
