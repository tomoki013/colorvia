import SwiftUI

/// The entry point for reporting a wrong border, name or region from the map
/// it is wrong on. Opens the shared contact form as a bug report with the
/// country attached, rather than sending people to Settings to describe from
/// memory which map they meant.
struct ReportMapIssueLink: View {
  let countryCode: String
  let countryName: String
  var regionalMapRegionCount: Int?

  var body: some View {
    NavigationLink {
      ContactSupportView(
        initialCategory: .bug,
        attachedContext: MapIssueReportContext.make(
          countryCode: countryCode,
          countryName: countryName,
          regionalMapRegionCount: regionalMapRegionCount
        )
      )
    } label: {
      Label(L10n.text("report.map_issue"), systemImage: "exclamationmark.bubble")
        .font(.subheadline)
        .foregroundStyle(ColorviaTheme.secondaryInk)
    }
    .accessibilityIdentifier("report-map-issue")
  }
}
