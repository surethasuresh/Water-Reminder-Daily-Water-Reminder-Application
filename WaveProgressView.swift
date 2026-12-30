import SwiftUI

struct WaveShape: Shape {
    var progress: Double
    var phase: Double
    var amplitude: CGFloat = 7

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(progress, phase) }
        set {
            progress = newValue.first
            phase = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let clamped = min(max(progress, 0), 1)
        let waterHeight = rect.height * (1 - clamped)

        if clamped <= 0 {
            return path
        }

        path.move(to: CGPoint(x: 0, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: waterHeight))

        let waveLength = rect.width / 1.2
        let currentAmplitude = clamped >= 0.99 ? 2.0 : amplitude

        for x in stride(from: 0, through: rect.width, by: 2) {
            let relativeX = x / waveLength
            let sine = sin(relativeX * 2 * .pi + phase)
            let y = waterHeight + sine * currentAmplitude
            path.addLine(to: CGPoint(x: x, y: y))
        }

        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}

struct WaveProgressView: View {
    let consumedMl: Int
    let goalMl: Int
    let unit: VolumeUnit

    private var progress: Double {
        guard goalMl > 0 else { return 0 }
        return Double(consumedMl) / Double(goalMl)
    }

    private var percentageText: String {
        let pct = Int((progress * 100).rounded())
        return "\(pct)%"
    }

    private var remainingText: String {
        let remaining = max(0, goalMl - consumedMl)
        if remaining == 0 {
            return "Goal reached!"
        }
        return "\(unit.format(remaining)) to go"
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate * 2.2

            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.08))

                WaveShape(progress: progress, phase: phase, amplitude: 6)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.cyan.opacity(0.45),
                                Color.accentColor.opacity(0.75)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .clipShape(Circle())
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)

                Circle()
                    .stroke(Color.accentColor.opacity(0.2), lineWidth: 10)

                Circle()
                    .trim(from: 0, to: min(progress, 1.0))
                    .stroke(
                        Color.accentColor,
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: progress)

                VStack(spacing: 4) {
                    Text(percentageText)
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())

                    Text("\(unit.format(consumedMl)) / \(unit.format(goalMl))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Label(
                        remainingText,
                        systemImage: consumedMl >= goalMl ? "checkmark.seal.fill" : "drop.fill"
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(consumedMl >= goalMl ? .green : .accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.top, 4)
                }
                .padding()
            }
        }
        .frame(width: 230, height: 230)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Hydration progress")
        .accessibilityValue("\(percentageText), \(unit.format(consumedMl)) of \(unit.format(goalMl))")
    }
}
