import SwiftUI

struct SubdivisionMapScreen: View {
  @Environment(AppState.self) private var appState
  @State private var showingPicker = false
  @State private var showingShareSheet = false
  @State private var isStatisticsExpanded = false
  @State private var showingMapIssueReport = false
  let definition: CountrySubdivisionDefinition

  var body: some View {
    GeometryReader { proxy in
      ZStack(alignment: .bottomTrailing) {
        SubdivisionMapView(
          subdivisions: geometry,
          visitedCodes: visitedCodes,
          visitedColor: appState.mapColor.color
        )
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .padding(.bottom, StatisticsSheetMetrics.collapsedHeight - 22)

        if !isStatisticsExpanded {
          FloatingAddButton(accessibilityLabel: L10n.text("subdivision.choose")) {
            showingPicker = true
          }
          .transition(.scale(scale: 0.8).combined(with: .opacity))
        }

        SubdivisionStatisticsSheet(
          definition: definition,
          isExpanded: $isStatisticsExpanded,
          containerHeight: proxy.size.height
        )
      }
    }
    .background(ColorviaTheme.background.ignoresSafeArea())
    .bottomBannerAd()
    .navigationTitle(definition.localizedCountryName)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItemGroup(placement: .topBarTrailing) {
        Button {
          showingShareSheet = true
        } label: {
          Image(systemName: "square.and.arrow.up")
        }
        .accessibilityLabel(L10n.text("common.share"))

        Menu {
          Button {
            showingMapIssueReport = true
          } label: {
            Label(L10n.text("report.map_issue"), systemImage: "exclamationmark.bubble")
          }
        } label: {
          Image(systemName: "ellipsis.circle")
        }
        .accessibilityLabel(L10n.text("report.map_issue"))
      }
    }
    .navigationDestination(isPresented: $showingMapIssueReport) {
      ContactSupportView(
        initialCategory: .bug,
        attachedContext: MapIssueReportContext.make(
          countryCode: definition.countryCode,
          countryName: definition.localizedCountryName,
          regionalMapRegionCount: definition.totalCount
        )
      )
    }
    .sheet(isPresented: $showingPicker) {
      SubdivisionListView(
        definition: definition,
        initialSelection: visitedCodes
      ) { selection in
        Task {
          await appState.replaceVisitedSubdivisions(
            countryCode: definition.countryCode,
            with: selection
          )
        }
      }
    }
    .sheet(isPresented: $showingShareSheet) {
      SubdivisionShareSheet(
        definition: definition,
        geometry: geometry,
        visitedCodes: visitedCodes,
        visitedColor: appState.mapColor.color
      )
    }
    .tint(ColorviaTheme.accentDeep)
  }

  private var geometry: [MapShape] {
    appState.subdivisionGeometryByCountry[definition.countryCode, default: []]
  }

  private var visitedCodes: Set<String> {
    appState.visitedSubdivisionCodes(countryCode: definition.countryCode)
  }
}

private struct SubdivisionStatisticsSheet: View {
  @Environment(AppState.self) private var appState
  let definition: CountrySubdivisionDefinition
  @Binding var isExpanded: Bool
  let containerHeight: CGFloat

  var body: some View {
    let groups = appState.subdivisionGroupProgress(countryCode: definition.countryCode)
    StatisticsSheet(
      isExpanded: $isExpanded,
      containerHeight: containerHeight,
      count: .init(
        icon: "map",
        value: "\(appState.visitedSubdivisionCount(countryCode: definition.countryCode))",
        suffix: L10n.text("unit.regions")
      ),
      percentage: .percentage(
        appState.subdivisionPercentage(countryCode: definition.countryCode)
      )
    ) {
      Text(summary(of: groups))
        .font(.subheadline)
        .foregroundStyle(ColorviaTheme.secondaryInk)
        .lineLimit(1)
        .padding(.horizontal, 22)
        .padding(.top, 18)
    } expanded: {
      ScrollView {
        LazyVStack(spacing: 0) {
          if !groups.isEmpty {
            StatisticsSheetCaption(text: L10n.text("subdivision.by_group"))
              .padding(.top, 15)
            ForEach(groups) { group in
              StatisticsSheetRow(title: group.name, value: "\(group.visited) / \(group.total)")
                .accessibilityElement(children: .combine)
            }
            Divider()
              .padding(.horizontal, 24)
              .padding(.vertical, 12)
          }
          ForEach(visitedSubdivisions) { subdivision in
            HStack {
              Text(subdivision.localizedName)
              Spacer()
              Text(subdivision.code).foregroundStyle(ColorviaTheme.secondaryInk)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
          }
        }
      }
      .scrollIndicators(.hidden)
    }
  }

  /// The first groups with a visit, e.g. "Kantō 3  /  Kinki 2".
  private func summary(of groups: [SubdivisionGroupProgress]) -> String {
    let entries = groups.filter { $0.visited > 0 }.prefix(2)
    if entries.isEmpty { return L10n.text("stats.swipe_up") }
    return entries.map { "\($0.name) \($0.visited)" }.joined(separator: "  /  ")
  }

  private var visitedSubdivisions: [AdministrativeSubdivision] {
    let codes = appState.visitedSubdivisionCodes(countryCode: definition.countryCode)
    return appState.subdivisionsByCountry[definition.countryCode, default: []].filter {
      codes.contains($0.id)
    }
  }
}
