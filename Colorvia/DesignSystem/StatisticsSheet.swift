import SwiftUI

/// The card that sits under every full-screen map: two headline numbers and a
/// line of detail when collapsed, a scrolling breakdown when pulled up.
///
/// Its height only changes when a drag ends, so the map behind it is not
/// redrawn on every frame of the gesture.
struct StatisticsSheet<Collapsed: View, Expanded: View>: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Binding var isExpanded: Bool
  let containerHeight: CGFloat
  let count: StatisticsSheetFigure
  let percentage: StatisticsSheetFigure
  @ViewBuilder let collapsed: Collapsed
  @ViewBuilder let expanded: Expanded

  var body: some View {
    VStack(spacing: 0) {
      dragHandle

      HStack(spacing: 0) {
        figure(count)
        Divider().frame(height: 66)
        figure(percentage)
      }
      .padding(.horizontal, 22)
      .contentShape(Rectangle())
      .gesture(dragGesture)

      if isExpanded {
        VStack(spacing: 0) {
          Divider().padding(.top, 18)
          expanded
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
      } else {
        collapsed.transition(.opacity)
      }
    }
    .frame(maxWidth: .infinity)
    .frame(height: expandedHeight, alignment: .top)
    .background(
      ColorviaTheme.card,
      in: UnevenRoundedRectangle(topLeadingRadius: 36, topTrailingRadius: 36)
    )
    .shadow(color: ColorviaTheme.ink.opacity(0.09), radius: 22, y: -4)
    .offset(y: isExpanded ? 0 : expandedHeight - StatisticsSheetMetrics.collapsedHeight)
    .accessibilityAction(named: toggleLabel) {
      setExpanded(!isExpanded)
    }
    .accessibilityIdentifier("statistics-sheet")
  }

  private var dragHandle: some View {
    Capsule()
      .fill(ColorviaTheme.border.opacity(0.7))
      .frame(width: 42, height: 5)
      .frame(maxWidth: .infinity)
      .frame(height: 25)
      .contentShape(Rectangle())
      .gesture(dragGesture)
      .accessibilityLabel(toggleLabel)
  }

  private func figure(_ figure: StatisticsSheetFigure) -> some View {
    VStack(spacing: 7) {
      Image(systemName: figure.icon)
        .font(.title2)
        .frame(width: 43, height: 43)
        .background(ColorviaTheme.sea, in: Circle())
      HStack(alignment: .firstTextBaseline, spacing: 3) {
        Text(figure.value).font(.system(size: 35, weight: .light, design: .serif))
        Text(figure.suffix).font(.subheadline)
      }
    }
    .foregroundStyle(ColorviaTheme.ink)
    .frame(maxWidth: .infinity)
  }

  private var toggleLabel: String {
    isExpanded ? L10n.text("stats.close") : L10n.text("stats.open")
  }

  private var expandedHeight: CGFloat {
    min(containerHeight * 0.78, 660)
  }

  private var dragGesture: some Gesture {
    DragGesture(minimumDistance: 4)
      .onEnded { value in
        let projected = value.predictedEndTranslation.height
        setExpanded(isExpanded ? projected < 90 : projected < -70)
      }
  }

  private func setExpanded(_ expanded: Bool) {
    withAnimation(reduceMotion ? nil : .snappy(duration: 0.26)) {
      isExpanded = expanded
    }
  }
}

struct StatisticsSheetFigure {
  let icon: String
  let value: String
  let suffix: String

  static func percentage(_ value: Double) -> StatisticsSheetFigure {
    .init(
      icon: "chart.pie",
      value: value.formatted(.number.precision(.fractionLength(1))),
      suffix: "%"
    )
  }
}

enum StatisticsSheetMetrics {
  static let collapsedHeight: CGFloat = 168
}

/// A name and a figure, as listed in an expanded statistics sheet.
struct StatisticsSheetRow: View {
  let title: String
  let value: String

  var body: some View {
    HStack {
      Text(title)
      Spacer()
      Text(value).foregroundStyle(ColorviaTheme.secondaryInk)
    }
    .font(.subheadline)
    .padding(.horizontal, 24)
    .padding(.vertical, 8)
  }
}

struct StatisticsSheetCaption: View {
  let text: String

  var body: some View {
    Text(text)
      .font(.caption.weight(.semibold))
      .foregroundStyle(ColorviaTheme.secondaryInk)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, 24)
      .padding(.bottom, 5)
  }
}
