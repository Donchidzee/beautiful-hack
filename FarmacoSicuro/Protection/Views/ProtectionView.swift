import ReplayKit
import SwiftUI
import UIKit

struct ProtectionView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var protection = Protection()
    @State private var picker = RPSystemBroadcastPickerView()
    @State private var openArticle: Article?
    @State private var alertToMarkSafe: ProtectionAlert?

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    Section {
                        VStack(spacing: 24) {
                            ProtectionHero(
                                state: protection.state,
                                threats: protection.threatsFlagged,
                                readiness: protection.readiness,
                                isMet: protection.isMet
                            )
                            if protection.state == .almostReady, let settings = URL(string: UIApplication.openSettingsURLString) {
                                Link(destination: settings) {
                                    Text("Open Settings")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.large)
                            }
                            PrimaryButton(
                                title: protection.isActive ? "Turn Off Protection" : "Turn On Protection",
                                hint: "Opens the system panel to share your screen with FarmacoSicuro.",
                                action: toggle
                            )
                        }
                        .padding(.vertical, 8)
                    }
                    .listRowBackground(Color.clear)

                    history

                    articles
                }
                .listStyle(.insetGrouped)
                .markSafeConfirmation(for: $alertToMarkSafe, markSafe: protection.markSafe)
                .safeAreaBar(edge: .top) {
                    summary(scrollingWith: proxy)
                }
            }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: ProtectionAlert.self) { alert in
                AlertDetailView(alert: alert, markSafe: protection.markSafe)
            }
            .sheet(item: $openArticle) { article in
                ArticleView(article: article)
            }
            .background {
                BroadcastPicker(picker: picker)
                    .frame(width: 1, height: 1)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
            .sensoryFeedback(.warning, trigger: protection.alerts.first?.id)
            .task { await protection.follow() }
            .task(id: scenePhase) {
                if scenePhase == .active { await protection.checkPermissions() }
            }
        }
    }

    private func summary(scrollingWith proxy: ScrollViewProxy) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                SummaryChip(
                    symbolName: "exclamationmark.triangle.fill",
                    title: "Threats Today",
                    value: protection.alertsToday.formatted(),
                    tint: .orange,
                    action: protection.alerts.first.map { first in
                        { withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(first.id, anchor: .top) } }
                    }
                )
                SummaryChip(
                    symbolName: "checkmark.seal.fill",
                    title: "Official Lists",
                    value: "AIFA and Ministry",
                    tint: .blue
                ) {
                    openArticle = .officialLists
                }
                SummaryChip(
                    symbolName: "play.circle.fill",
                    title: "Test Alert",
                    value: protection.isSimulating ? "Coming Up" : "Try It",
                    tint: .purple,
                    action: protection.isSimulating ? nil : {
                        Task { await protection.simulate() }
                    }
                )
            }
            .padding(.vertical, 8)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 20, for: .scrollContent)
    }

    private var history: some View {
        Section {
            if protection.alerts.isEmpty {
                Label {
                    Text("No threats flagged yet")
                } icon: {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(.green)
                }
            } else {
                ForEach(protection.alerts) { alert in
                    NavigationLink(value: alert) {
                        AlertRow(alert: alert)
                    }
                    .id(alert.id)
                    .swipeActions {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            protection.delete(alert)
                        }
                        Button("Mark as Safe", systemImage: "checkmark.shield") {
                            alertToMarkSafe = alert
                        }
                        .tint(.green)
                    }
                }
            }
        } header: {
            HStack {
                Text("Recent Threats")
                Spacer()
                if !protection.alerts.isEmpty {
                    Button("Clear", role: .destructive) {
                        protection.clearAlerts()
                    }
                    .textCase(nil)
                }
            }
        } footer: {
            Text(protection.alerts.isEmpty
                ? "Sites and ads that FarmacoSicuro flags appear here."
                : "Flagged by mistake? Swipe left on a threat and tap Mark as Safe.")
        }
    }

    private var articles: some View {
        Section("Articles") {
            VStack(spacing: 16) {
                ForEach(Article.all) { article in
                    Button {
                        openArticle = article
                    } label: {
                        ArticleCard(article: article)
                    }
                    .buttonStyle(.plain)
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private func toggle() {
        Task {
            if !protection.isActive {
                await protection.prepareToStart()
            }
            picker.open()
        }
    }
}

#Preview {
    ProtectionView()
}
