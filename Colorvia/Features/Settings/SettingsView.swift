import SwiftUI

struct SettingsView: View {
  @Environment(AppState.self) private var appState
  @Environment(AdServiceController.self) private var adController
  @Environment(\.dismiss) private var dismiss
  @State private var confirmingReset = false
  @State private var showingLockedColorNotice = false

  var body: some View {
    NavigationStack {
      List {
        removeAdsSection
        personalizationSection
        dataSection
        supportSection
        informationSection
        copyrightText
      }
      .scrollContentBackground(.hidden)
      .background(ColorviaTheme.background)
      .navigationTitle(L10n.text("settings.title"))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button {
            dismiss()
          } label: {
            Image(systemName: "xmark")
          }
          .accessibilityLabel(L10n.text("common.close"))
        }
      }
      .alert(L10n.text("premium.locked_color"), isPresented: $showingLockedColorNotice) {
        Button("OK", role: .cancel) {}
      } message: {
        Text(L10n.text("premium.perks"))
      }
      .confirmationDialog(L10n.text("settings.reset_confirm"), isPresented: $confirmingReset) {
        Button(L10n.text("common.delete"), role: .destructive) {
          Task {
            await appState.resetAllData()
            dismiss()
          }
        }
      }
    }
    .presentationDetents([.large])
    .presentationDragIndicator(.visible)
    .presentationContentInteraction(.scrolls)
    .tint(ColorviaTheme.accentDeep)
    .preferredColorScheme(appState.appearance.colorScheme)
  }

  private var personalizationSection: some View {
    Section(L10n.text("settings.personalization")) {
      HStack {
        Label(L10n.text("settings.theme"), systemImage: "circle.lefthalf.filled")
        Spacer()
        Picker(
          L10n.text("settings.theme"),
          selection: Binding(
            get: { appState.appearance },
            set: { appState.setAppearance($0) }
          )
        ) {
          ForEach(AppearancePreference.allCases, id: \.self) { appearance in
            Text(appearance.localizedName).tag(appearance)
          }
        }
        .labelsHidden()
        .pickerStyle(.menu)
      }
      HStack {
        Label(L10n.text("settings.map_color"), systemImage: "paintpalette")
        Spacer()
        Picker(
          L10n.text("settings.map_color"),
          selection: Binding(
            get: { appState.mapColor },
            set: { newValue in
              // A locked supporter colour points at the purchase card at the
              // top of this screen instead of silently doing nothing.
              if !appState.setMapColor(newValue) { showingLockedColorNotice = true }
            }
          )
        ) {
          ForEach(MapColorPreference.allCases, id: \.self) { mapColor in
            HStack {
              Circle()
                .fill(mapColor.color)
                .frame(width: 10, height: 10)
              Text(mapColor.localizedName)
              if !appState.canUse(mapColor) {
                Image(systemName: "lock.fill")
                  .accessibilityLabel(L10n.text("premium.locked_color"))
              }
            }
            .tag(mapColor)
          }
        }
        .labelsHidden()
        .pickerStyle(.menu)
      }
      Button {
        openAppSettings()
      } label: {
        settingLinkRow(
          icon: "character.bubble",
          title: L10n.text("settings.language"),
          subtitle: Locale.current.localizedString(forLanguageCode: currentLanguageCode)
        )
      }
    }
  }

  @ViewBuilder
  private var removeAdsSection: some View {
    if AppConfiguration.current.adsEnabled {
      Section {
        RemoveAdsOfferView()
      }
      .listRowInsets(EdgeInsets())
      .listRowBackground(Color.clear)
    }
  }

  private var dataSection: some View {
    Section {
      NavigationLink {
        DataManagementView {
          confirmingReset = true
        }
      } label: {
        settingLinkRow(
          icon: "externaldrive",
          title: L10n.text("settings.data_management"),
          subtitle: L10n.countryCount(appState.visitedCountryCount),
          showsExternalIndicator: false
        )
      }
    }
  }

  private var supportSection: some View {
    Section(L10n.text("settings.support")) {
      NavigationLink {
        InAppArticleView(page: .guide)
      } label: {
        internalRow(icon: "book.closed", title: L10n.text("settings.guide"))
      }
      NavigationLink {
        InAppArticleView(page: .faq)
      } label: {
        internalRow(icon: "questionmark.circle", title: L10n.text("settings.faq"))
      }
      NavigationLink {
        ContactSupportView()
      } label: {
        internalRow(icon: "envelope", title: L10n.text("settings.contact"))
      }
      NavigationLink {
        AppUpdatesView()
      } label: {
        internalRow(icon: "sparkles", title: L10n.text("settings.updates"))
      }
    }
  }

  private var informationSection: some View {
    Section(L10n.text("settings.information")) {
      NavigationLink {
        AppDetailsView()
      } label: {
        settingLinkRow(
          icon: "info.circle",
          title: L10n.text("settings.app_details"),
          showsExternalIndicator: false
        )
      }
      NavigationLink {
        SupportedRegionsView()
      } label: {
        settingLinkRow(
          icon: "map",
          title: localizedLegalText(
            english: "Supported regional maps",
            japanese: "対応地域一覧"
          ),
          showsExternalIndicator: false
        )
      }
      NavigationLink {
        LegalDocumentView(
          title: L10n.text("settings.privacy"),
          url: SupportAPIConfiguration.privacyPolicy,
          sections: BundledLegalDocument.privacy.sections
        )
      } label: {
        internalRow(icon: "hand.raised", title: L10n.text("settings.privacy"))
      }
      if adController.isPrivacyOptionsRequired {
        Button {
          Task { await adController.presentPrivacyOptions() }
        } label: {
          internalRow(
            icon: "checkmark.shield",
            title: localizedLegalText(
              english: "Ad privacy options",
              japanese: "広告のプライバシー設定"
            )
          )
        }
        .foregroundStyle(ColorviaTheme.ink)
      }
      NavigationLink {
        LegalDocumentView(
          title: L10n.text("settings.terms"),
          url: SupportAPIConfiguration.termsOfService,
          sections: BundledLegalDocument.terms.sections
        )
      } label: {
        internalRow(icon: "doc.text", title: L10n.text("settings.terms"))
      }
      NavigationLink {
        LegalDocumentView(
          title: InAppArticlePage.commercial.title,
          url: SupportAPIConfiguration.commercialTransactions,
          sections: InAppArticlePage.commercial.sections
        )
      } label: {
        internalRow(icon: "building.columns", title: InAppArticlePage.commercial.title)
      }
      NavigationLink {
        OpenSourceLicensesView()
      } label: {
        settingLinkRow(
          icon: "chevron.left.forwardslash.chevron.right",
          title: L10n.text("settings.licenses"),
          showsExternalIndicator: false
        )
      }
    }
  }

  private var copyrightText: some View {
    Text("©︎ Tomokichi Studio")
      .font(.footnote)
      .foregroundStyle(ColorviaTheme.secondaryInk)
      .frame(maxWidth: .infinity)
      .listRowBackground(Color.clear)
      .listRowSeparator(.hidden)
      .padding(.top, 6)
  }

  private func internalRow(icon: String, title: String) -> some View {
    settingLinkRow(
      icon: icon,
      title: title,
      showsExternalIndicator: false
    )
  }

  private func settingLinkRow(
    icon: String,
    title: String,
    subtitle: String? = nil,
    destructive: Bool = false,
    showsExternalIndicator: Bool = true
  ) -> some View {
    HStack(spacing: 12) {
      Image(systemName: icon)
        .frame(width: 22)
      Text(title)
      Spacer()
      if let subtitle {
        Text(subtitle)
          .font(.subheadline)
          .foregroundStyle(ColorviaTheme.secondaryInk)
          .lineLimit(1)
      }
      if showsExternalIndicator {
        Image(systemName: "arrow.up.right")
          .font(.caption.weight(.semibold))
          .foregroundStyle(ColorviaTheme.secondaryInk)
      }
    }
    .foregroundStyle(destructive ? Color.red : ColorviaTheme.ink)
  }

  private var currentLanguageCode: String {
    Locale.current.language.languageCode?.identifier ?? "en"
  }

  private func openAppSettings() {
    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
    UIApplication.shared.open(url)
  }
}
