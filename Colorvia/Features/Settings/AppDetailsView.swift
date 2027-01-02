import SwiftUI

struct AppDetailsView: View {
  @Environment(AdServiceController.self) private var adController
  @Environment(AdEntitlementStore.self) private var entitlementStore

  var body: some View {
    List {
      Section(
        localizedLegalText(english: "Version information", japanese: "バージョン情報")
      ) {
        LabeledContent(L10n.text("settings.version"), value: appVersion)
        LabeledContent(
          localizedLegalText(english: "Build", japanese: "ビルド"),
          value: buildNumber
        )
        LabeledContent(
          localizedLegalText(english: "Minimum OS", japanese: "対応OS"),
          value: "iOS 18.0+"
        )
      }

      Section(
        localizedLegalText(english: "App capabilities", japanese: "アプリの機能")
      ) {
        detailRow(
          icon: "person.crop.circle.badge.xmark",
          title: localizedLegalText(english: "Account", japanese: "アカウント"),
          value: localizedLegalText(english: "Not required", japanese: "不要")
        )
        detailRow(
          icon: "internaldrive",
          title: localizedLegalText(english: "Visit data", japanese: "訪問データ"),
          value: localizedLegalText(english: "Stored on this device", japanese: "この端末内に保存")
        )
        detailRow(
          icon: "wifi.slash",
          title: localizedLegalText(english: "Maps and search", japanese: "地図と検索"),
          value: localizedLegalText(english: "Available offline", japanese: "オフライン対応")
        )
        detailRow(
          icon: "rectangle.badge.checkmark",
          title: localizedLegalText(english: "Advertising", japanese: "広告"),
          value: advertisingStatus
        )
      }

      Section(
        localizedLegalText(english: "Coverage", japanese: "収録内容")
      ) {
        detailRow(
          icon: "globe",
          title: localizedLegalText(english: "World map", japanese: "世界地図"),
          value: localizedLegalText(english: "195 countries", japanese: "195か国")
        )
        detailRow(
          icon: "map",
          title: localizedLegalText(english: "Regional maps", japanese: "国内地域地図"),
          value: localizedLegalText(english: "11 countries", japanese: "11か国")
        )
        detailRow(
          icon: "character.bubble",
          title: localizedLegalText(english: "Interface languages", japanese: "表示言語"),
          value: localizedLegalText(english: "11 languages", japanese: "11言語")
        )
      }

      Section(
        localizedLegalText(english: "Links and support", japanese: "リンクとサポート")
      ) {
        Link(destination: AppConfiguration.current.marketingURL) {
          LabeledContent(L10n.text("settings.official_site"), value: "colorvia.tmkch.io")
        }
        // The address shown stays short and readable; the link itself carries
        // the app so the shared form arrives pre-selected, and the locale so a
        // Japanese reader lands on the Japanese page.
        Link(destination: localizedLegalURL(AppConfiguration.current.supportURL)) {
          LabeledContent(L10n.text("settings.support"), value: "tmkch.io/support")
        }
        if let emailURL = URL(string: "mailto:support@tmkch.io?subject=Colorvia") {
          Link(destination: emailURL) {
            LabeledContent(L10n.text("settings.email"), value: "support@tmkch.io")
          }
        }
      }
    }
    .scrollContentBackground(.hidden)
    .background(ColorviaTheme.background)
    .navigationTitle(L10n.text("settings.app_details"))
    .navigationBarTitleDisplayMode(.inline)
  }

  private var appVersion: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
  }

  private var buildNumber: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
  }

  private var advertisingStatus: String {
    if entitlementStore.isAdFree {
      return localizedLegalText(english: "Removed (purchased)", japanese: "削除済み(購入済み)")
    }
    #if DEBUG
      return localizedLegalText(english: "Google test banner", japanese: "Googleテストバナー")
    #else
      return adController.canShowAds
        ? localizedLegalText(english: "Enabled", japanese: "有効")
        : localizedLegalText(english: "Disabled", japanese: "無効")
    #endif
  }

  private func detailRow(icon: String, title: String, value: String) -> some View {
    LabeledContent {
      Text(value)
        .foregroundStyle(ColorviaTheme.secondaryInk)
        .multilineTextAlignment(.trailing)
    } label: {
      Label(title, systemImage: icon)
    }
  }
}
