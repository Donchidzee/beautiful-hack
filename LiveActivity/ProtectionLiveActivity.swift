import ActivityKit
import SwiftUI
import WidgetKit

/// The protection in the Dynamic Island: it turns red the moment an illegal seller is on screen.
struct ProtectionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ProtectionAttributes.self) { context in
            ProtectionBanner(state: context.state)
        } dynamicIsland: { context in
            let status = context.state.status
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    StatusSymbol(status: status)
                        .font(.title)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(context.state.detail)
                        if status.isWarning {
                            Text(CareAdvice.text)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                StatusSymbol(status: status)
            } compactTrailing: {
                Text(status.shortTitle)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(status.tint)
            } minimal: {
                StatusSymbol(status: status)
            }
            .keylineTint(status.tint)
        }
    }
}

#Preview("Dynamic Island", as: .dynamicIsland(.expanded), using: ProtectionAttributes()) {
    ProtectionLiveActivity()
} contentStates: {
    ProtectionAttributes.ContentState(status: .watching, title: ProtectionStatus.watching.title, detail: ProtectionActivity.watchingDetail)
    ProtectionAttributes.ContentState(status: .illegal, title: "Illegal Sale in Italy", detail: "This medicine needs a prescription, so no website can sell it in Italy.")
}
