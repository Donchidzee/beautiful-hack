import SwiftUI

/// The rules' verdict, above the answer that explains it.
struct VerdictCard: View {
    let verdict: Verdict

    private var status: ProtectionStatus? {
        ProtectionStatus(verdict)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(verdict.title, systemImage: status?.symbolName ?? "magnifyingglass")
                .font(.headline)
                .foregroundStyle(status?.tint ?? .secondary)
            Text(verdict.explanation)
            ForEach(verdict.reasons, id: \.self) { reason in
                Label(reason, systemImage: "smallcircle.filled.circle")
                    .labelStyle(.titleAndIcon)
            }
            if let advice = verdict.advice {
                Text(advice)
                    .bold()
            }
            if let host = verdict.host {
                Text(host)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if status?.isWarning == true {
                Text(CareAdvice.text)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background((status?.tint ?? .secondary).opacity(0.12), in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}
