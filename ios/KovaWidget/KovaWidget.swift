// Kova Home Screen & Lock Screen WidgetKit Extension (iOS 16+)
// Reads offline summary written by `KovaNativeBridge.syncWidgetSummary`
// via App Group `group.com.kova.kova` and deep-links straight to `kova://expense`.
// Note: Add as a Widget Extension target in Xcode when signing with a paid Apple Developer account
// (kept outside Runner target so free-Apple-ID sideloaded IPAs stay within the 3 App ID limit).

import SwiftUI
import WidgetKit

struct KovaWidgetEntry: TimelineEntry {
  let date: Date
  let dailySafeSpend: Int
  let monthExpense: Int
  let monthBudget: Int
  let availableCash: Int
}

struct KovaWidgetProvider: TimelineProvider {
  func placeholder(in context: Context) -> KovaWidgetEntry {
    KovaWidgetEntry(
      date: Date(),
      dailySafeSpend: 320_000,
      monthExpense: 4_200_000,
      monthBudget: 10_000_000,
      availableCash: 24_500_000
    )
  }

  func getSnapshot(in context: Context, completion: @escaping (KovaWidgetEntry) -> Void) {
    completion(loadEntry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<KovaWidgetEntry>) -> Void) {
    let entry = loadEntry()
    let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
    completion(Timeline(entries: [entry], policy: .after(next)))
  }

  private func loadEntry() -> KovaWidgetEntry {
    let defaults = UserDefaults(suiteName: "group.com.kova.kova") ?? UserDefaults.standard
    return KovaWidgetEntry(
      date: Date(),
      dailySafeSpend: defaults.integer(forKey: "kova_widget_dailySafeSpend"),
      monthExpense: defaults.integer(forKey: "kova_widget_monthExpense"),
      monthBudget: defaults.integer(forKey: "kova_widget_monthBudget"),
      availableCash: defaults.integer(forKey: "kova_widget_availableCash")
    )
  }
}

private func formatShortVnd(_ amount: Int) -> String {
  let absVal = abs(amount)
  if absVal >= 1_000_000 {
    let tr = Double(absVal) / 1_000_000.0
    return String(format: "%.1f tr", tr).replacingOccurrences(of: ".0", with: "")
  }
  if absVal >= 1_000 {
    return "\(absVal / 1_000)k"
  }
  return "\(absVal)đ"
}

struct KovaWidgetView: View {
  @Environment(\.widgetFamily) var family
  let entry: KovaWidgetEntry

  var body: some View {
    switch family {
    case .accessoryRectangular:
      VStack(alignment: .leading, spacing: 2) {
        Text("KOVA · HÔM NAY")
          .font(.caption2.bold())
          .foregroundStyle(.secondary)
        Text("Còn \(formatShortVnd(entry.dailySafeSpend))/ngày")
          .font(.headline.bold())
        Text("Đã chi \(formatShortVnd(entry.monthExpense))")
          .font(.caption2)
          .foregroundStyle(.secondary)
      }
      .widgetURL(URL(string: "kova://expense"))

    case .accessoryCircular:
      ZStack {
        AccessoryWidgetBackground()
        VStack(spacing: 1) {
          Image(systemName: "plus")
            .font(.caption.bold())
          Text(formatShortVnd(entry.dailySafeSpend))
            .font(.system(size: 10, weight: .bold))
            .minimumScaleFactor(0.7)
        }
      }
      .widgetURL(URL(string: "kova://expense"))

    default:
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Text("KOVA")
            .font(.caption2.bold())
            .foregroundColor(Color(red: 0.06, green: 0.72, blue: 0.51))
          Spacer()
          Link(destination: URL(string: "kova://expense")!) {
            Image(systemName: "plus.circle.fill")
              .font(.title3)
              .foregroundColor(Color(red: 0.06, green: 0.72, blue: 0.51))
          }
        }
        Spacer()
        Text("Hôm nay còn tiêu được")
          .font(.caption2)
          .foregroundStyle(.secondary)
        Text("\(formatShortVnd(entry.dailySafeSpend)) ₫")
          .font(.title2.bold())
          .minimumScaleFactor(0.7)
        if entry.monthBudget > 0 {
          let ratio = min(1.0, max(0.0, Double(entry.monthExpense) / Double(entry.monthBudget)))
          ProgressView(value: ratio)
            .tint(ratio >= 1.0 ? .red : Color(red: 0.06, green: 0.72, blue: 0.51))
        }
      }
      .padding(14)
      .widgetURL(URL(string: "kova://expense"))
    }
  }
}

@main
struct KovaWidget: Widget {
  let kind = "KovaWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: KovaWidgetProvider()) { entry in
      KovaWidgetView(entry: entry)
    }
    .configurationDisplayName("Kova · Hạn mức hôm nay")
    .description("Xem nhanh hạn mức chi tiêu an toàn trong ngày và ghi chi tiêu 1 chạm.")
    .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
  }
}
