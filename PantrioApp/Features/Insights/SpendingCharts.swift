import Charts
import PantrioCore
import SwiftUI

struct SpendingTrendChart: View {
  let points: [SpendingPoint]
  let currencyCode: String
  @Binding var selectedDate: Date?

  private var selectedPoint: SpendingPoint? {
    guard let selectedDate else { return nil }
    return points.min {
      abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
    }
  }

  var body: some View {
    Chart(points) { point in
      BarMark(
        x: .value("Period", point.date, unit: .month),
        y: .value("Spending", point.amount.chartDouble)
      )
      if selectedPoint?.id == point.id {
        RuleMark(x: .value("Selected", point.date))
          .annotation(position: .top) {
            Text(point.amount.formattedCurrency(code: currencyCode))
              .font(.caption.weight(.semibold))
              .padding(6)
              .background(.regularMaterial, in: .capsule)
          }
      }
    }
    .chartXSelection(value: $selectedDate)
    .chartYAxis {
      AxisMarks(format: Decimal.FormatStyle.Currency(code: currencyCode).presentation(.narrow))
    }
    .frame(minHeight: 240)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Grocery spending over time")
    .accessibilityValue(accessibilitySummary)
  }

  private var accessibilitySummary: String {
    guard !points.isEmpty else { return "No spending data" }
    let total = points.reduce(.zero) { $0 + $1.amount }
    return
      "\(points.count.formatted()) periods totaling \(total.formattedCurrency(code: currencyCode))."
  }
}

struct NamedAmountBarChart: View {
  let title: String
  let values: [NamedAmount]
  let currencyCode: String

  var body: some View {
    Chart(values.prefix(8)) { item in
      BarMark(
        x: .value("Amount", item.amount.chartDouble),
        y: .value("Name", item.name)
      )
      .annotation(position: .trailing) {
        Text(item.amount.formattedCurrency(code: currencyCode))
          .font(.caption2)
      }
    }
    .chartXAxis {
      AxisMarks(format: Decimal.FormatStyle.Currency(code: currencyCode).presentation(.narrow))
    }
    .frame(minHeight: max(220, CGFloat(min(values.count, 8)) * 42))
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(title)
    .accessibilityValue(
      values.prefix(8).map { "\($0.name), \($0.amount.formattedCurrency(code: currencyCode))" }
        .joined(separator: "; "))
  }
}

struct WasteTrendChart: View {
  let points: [SpendingPoint]
  let currencyCode: String
  @Binding var selectedDate: Date?

  var body: some View {
    Chart(points) { point in
      LineMark(
        x: .value("Month", point.date, unit: .month),
        y: .value("Possible waste", point.amount.chartDouble)
      )
      PointMark(
        x: .value("Month", point.date, unit: .month),
        y: .value("Possible waste", point.amount.chartDouble)
      )
    }
    .chartXSelection(value: $selectedDate)
    .chartYAxis {
      AxisMarks(format: Decimal.FormatStyle.Currency(code: currencyCode).presentation(.narrow))
    }
    .frame(minHeight: 220)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Possible food waste value over time")
    .accessibilityValue(
      points.map {
        "\($0.date.formatted(.dateTime.month(.wide).year())), \($0.amount.formattedCurrency(code: currencyCode))"
      }.joined(separator: "; "))
  }
}
