import SwiftUI

struct AddCustomDrinkSheet: View {
    @Environment(\.dismiss) private var dismiss

    let unit: VolumeUnit
    let onAdd: (Int, DrinkType, String?) -> Void

    @State private var selectedDrink: DrinkType = .water
    @State private var amountMl: Double = 250
    @State private var note: String = ""

    private let presetsMl = [150, 250, 350, 500, 750]

    var body: some View {
        NavigationStack {
            Form {
                Section("Drink Type") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(DrinkType.allCases) { type in
                            Button {
                                selectedDrink = type
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: type.systemImage)
                                        .foregroundStyle(selectedDrink == type ? .white : type.tintColor)
                                    Text(type.displayName)
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(
                                    selectedDrink == type ? type.tintColor : Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                                .foregroundStyle(selectedDrink == type ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                    .listRowBackground(Color.clear)
                }

                Section("Amount (\(unit.format(Int(amountMl))))") {
                    Slider(value: $amountMl, in: 50...1000, step: 25)
                        .tint(selectedDrink.tintColor)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(presetsMl, id: \.self) { preset in
                                Button {
                                    amountMl = Double(preset)
                                } label: {
                                    Text(unit.format(preset))
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(
                                            Int(amountMl) == preset
                                                ? selectedDrink.tintColor.opacity(0.2)
                                                : Color(.tertiarySystemFill),
                                            in: Capsule()
                                        )
                                        .foregroundStyle(
                                            Int(amountMl) == preset ? selectedDrink.tintColor : .primary
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Section("Optional Note") {
                    TextField("e.g., After morning walk", text: $note)
                }
            }
            .navigationTitle("Log Drink")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(Int(amountMl), selectedDrink, note)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
