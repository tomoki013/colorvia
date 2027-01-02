import SwiftUI

enum InAppArticlePage {
  case guide
  case faq
  case commercial

  var title: String {
    switch self {
    case .guide: L10n.text("settings.guide")
    case .faq: L10n.text("settings.faq")
    case .commercial:
      localizedLegalText(
        english: "Commercial transactions disclosure",
        japanese: "特定商取引法に基づく表記"
      )
    }
  }

  var sections: [(title: String, body: String)] {
    switch self {
    case .guide:
      [
        (
          L10n.text("guide.start.title"),
          L10n.text("guide.start.body")
        ),
        (
          L10n.text("guide.add.title"),
          L10n.text("guide.add.body")
        ),
        (
          L10n.text("guide.map.title"),
          L10n.text("guide.map.body")
        ),
      ]
    case .faq:
      [
        (
          L10n.text("faq.account.title"),
          L10n.text("faq.account.body")
        ),
        (
          L10n.text("faq.storage.title"),
          L10n.text("faq.storage.body")
        ),
        (
          L10n.text("faq.percentage.title"),
          L10n.text("faq.percentage.body")
        ),
      ]
    case .commercial:
      [
        (
          localizedLegalText(
            english: "Latest disclosure",
            japanese: "最新の表記"
          ),
          localizedLegalText(
            english:
              "Connect to the internet to view the current commercial transactions disclosure on the official Colorvia website.",
            japanese: "公式Colorviaサイトで最新の特定商取引法に基づく表記を確認するには、インターネットに接続してください。"
          )
        )
      ]
    }
  }
}

struct InAppArticleView: View {
  let page: InAppArticlePage

  var body: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 16) {
        ForEach(Array(page.sections.enumerated()), id: \.offset) { _, section in
          VStack(alignment: .leading, spacing: 9) {
            Text(section.title)
              .font(.headline)
              .foregroundStyle(ColorviaTheme.ink)
            Text(section.body)
              .font(.body)
              .foregroundStyle(ColorviaTheme.secondaryInk)
              .fixedSize(horizontal: false, vertical: true)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(18)
          .background(ColorviaTheme.card, in: RoundedRectangle(cornerRadius: 20))
        }

        // The guide and FAQ are where people land when something is wrong;
        // without this the only way on was back out to Settings.
        if page != .commercial {
          VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("faq.contact_prompt"))
              .font(.subheadline)
              .foregroundStyle(ColorviaTheme.secondaryInk)
            NavigationLink {
              ContactSupportView()
            } label: {
              Label(L10n.text("settings.contact"), systemImage: "envelope")
                .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(ColorviaTheme.accentDeep)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.horizontal, 4)
          .padding(.top, 4)
        }
      }
      .padding(20)
    }
    .background(ColorviaTheme.background)
    .navigationTitle(page.title)
    .navigationBarTitleDisplayMode(.inline)
  }
}
