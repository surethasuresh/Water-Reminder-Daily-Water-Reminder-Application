import Charts
import SwiftUI

struct HistoryView: View {
    let store: HydrationStore

    private var summaries: [DailySummary] {
        store.weeklySummaries(days: 7)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    statsGrid
                    weeklyChartCard
                    dailyBreakdownCard
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("History")
        }
    }

    private var statsGrid: some View {
        HStack(spacing: 10) {
            statTile(
                title: "Streak",
                value: "\(store.currentStreak()) days",
                icon: "flame.fill",
                color: .orange
            )
            statTile(
                title: "7-Day Avg",
                value: store.settings.unit.format(store.sevenDayAverageMl()),
                icon: "chart.bar.fill",
                color: .accentColor
            )
            statTile(
                title: "Best Day",
                value: store.settings.unit.format(store.bestDayMl()),
                icon: "trophy.fill",
                color: .yellow
            )
        }
    }

    private func statTile(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.weight(.bold))
                .minimumScaleFactor(0.8)
                .lineLimit(1)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
    }

    private var weeklyChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Last 7 Days")
                    .font(.headline)
                Spacer()
                Text("Goal: \(store.settings.unit.format(store.settings.dailyGoalMl))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Chart {
                ForEach(summaries) { day in
                    BarMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Intake", day.totalMl)
                    )
                    .foregroundStyle(day.isGoalMet ? Color.accentColor : Color.accentColor.opacity(0.45))
                    .cornerRadius(6)
                }

                RuleMark(y: .value("Goal", store.settings.dailyGoalMl))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .foregroundStyle(.green)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { value in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                }
            }
            .frame(height: 210)
        }
        .padding(16)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }

    private var dailyBreakdownCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Daily Breakdown")
                .font(.headline)

            ForEach(summaries.reversed()) { day in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(day.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                            .font(.subheadline.weight(.medium))
                        Text("\(day.entryCount) \(day.entryCount == 1 ? "entry" : "entries")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(store.settings.unit.format(day.totalMl))
                        .font(.subheadline.weight(.bold))
                    Image(systemName: day.isGoalMet ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(day.isGoalMet ? .green : .secondary)
                }
                .padding(.vertical, 6)
                if day.id != summaries.first?.id {
                    Divider()
                }
            }
        }
        .padding(16)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
    }
}
