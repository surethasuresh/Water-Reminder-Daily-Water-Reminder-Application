import SwiftUI

struct TodayView: View {
    @Bindable var store: HydrationStore
    var onOpenReminders: () -> Void

    @State private var showingCustomSheet = false

    private let quickAmountsMl: [(amount: Int, label: String, icon: String)] = [
        (150, "Cup", "cup.and.saucer.fill"),
        (250, "Glass", "drop.fill"),
        (350, "Mug", "mug.fill"),
        (500, "Bottle", "waterbottle.fill")
    ]

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let prefix: String
        switch hour {
        case 5..<12: prefix = "Good Morning"
        case 12..<17: prefix = "Good Afternoon"
        case 17..<22: prefix = "Good Evening"
        default: prefix = "Stay Hydrated"
        }
        let name = store.settings.userName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? prefix : "\(prefix), \(name)"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerCard
                    WaveProgressView(
                        consumedMl: store.todayTotalMl(),
                        goalMl: store.settings.dailyGoalMl,
                        unit: store.settings.unit
                    )
                    .padding(.vertical, 4)

                    reminderBanner
                    quickAddSection
                    todayLogSection
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Hydration")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCustomSheet = true
                    } label: {
                        Label("Custom", systemImage: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showingCustomSheet) {
                AddCustomDrinkSheet(unit: store.settings.unit) { amount, type, note in
                    withAnimation {
                        store.addEntry(amountMl: amount, drinkType: type, note: note)
                    }
                }
            }
        }
    }

    private var headerCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting)
                    .font(.title3.weight(.bold))
                Text(Date.now.formatted(date: .complete, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)
                Text("\(store.currentStreak())d")
                    .font(.subheadline.weight(.bold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(.secondarySystemGroupedBackground), in: Capsule())
        }
    }

    private var reminderBanner: some View {
        Button(action: onOpenReminders) {
            HStack(spacing: 12) {
                Image(systemName: store.settings.remindersEnabled ? "bell.badge.fill" : "bell.slash")
                    .font(.title3)
                    .foregroundStyle(store.settings.remindersEnabled ? Color.accentColor : .secondary)

                VStack(alignment: .leading, spacing: 2) {
                    if let next = store.nextReminderDate() {
                        Text("Next reminder at \(next.formatted(date: .omitted, time: .shortened))")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("Every \(store.settings.intervalMinutes) min during active hours")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Reminders are off")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("Tap to set gentle hourly water reminders")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var quickAddSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Quick Add")
                    .font(.headline)
                Spacer()
                if !store.todayEntries().isEmpty {
                    Button {
                        withAnimation {
                            store.undoLastTodayEntry()
                        }
                    } label: {
                        Label("Undo", systemImage: "arrow.uturn.backward")
                            .font(.caption.weight(.semibold))
                    }
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(quickAmountsMl, id: \.amount) { item in
                    Button {
                        withAnimation {
                            store.addEntry(amountMl: item.amount, drinkType: .water)
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.icon)
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 1) {
                                Text("+\(store.settings.unit.format(item.amount))")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.primary)
                                Text(item.label)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(
                            Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var todayLogSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Today's Log")
                    .font(.headline)
                Spacer()
                Text("\(store.todayEntries().count) entries")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            let items = store.todayEntries()
            if items.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "drop.degreesign")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("No water logged yet today")
                        .font(.subheadline.weight(.medium))
                    Text("Tap a Quick Add button above to log your first glass.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
            } else {
                VStack(spacing: 8) {
                    ForEach(items) { entry in
                        HStack(spacing: 12) {
                            Image(systemName: entry.drinkType.systemImage)
                                .foregroundStyle(entry.drinkType.tintColor)
                                .frame(width: 32, height: 32)
                                .background(entry.drinkType.tintColor.opacity(0.12), in: Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.drinkType.displayName)
                                    .font(.subheadline.weight(.semibold))
                                if let note = entry.note {
                                    Text(note)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(store.settings.unit.format(entry.amountMl))
                                    .font(.subheadline.weight(.bold))
                                Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }

                            Button(role: .destructive) {
                                withAnimation {
                                    store.deleteEntry(entry)
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(6)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(
                            Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                    }
                }
            }
        }
    }
}
