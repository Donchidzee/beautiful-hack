import SwiftUI

struct JourneyStepRow: View {
    let step: JourneyStep

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(step.id, format: .number)
                .font(.callout.bold())
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(.tint, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(step.title)
                    .font(.headline)
                Text(step.detail)
                    .font(.subheadline)
                Label(step.responsible, systemImage: "person.2")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let duration = step.duration {
                    Label(duration, systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Passo \(step.id): \(step.title)")
    }
}
