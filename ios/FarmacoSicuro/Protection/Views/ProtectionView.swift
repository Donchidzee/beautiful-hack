import ReplayKit
import SwiftUI
import UIKit

struct ProtectionView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Set when a notification asks for a threat's AIFA report.
    @Binding var threatToReport: UUID?

    @State private var protection = Protection()
    @State private var picker = RPSystemBroadcastPickerView()
    @State private var openArticle: Article?
    @State private var alertToMarkSafe: ProtectionAlert?
    @State private var alertToReport: ProtectionAlert?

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

                    blocking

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
                AlertDetailView(alert: alert, protection: protection)
            }
            .navigationDestination(for: ProtectionPage.self) { page in
                switch page {
                case .allThreats: AllThreatsView(protection: protection)
                }
            }
            .sheet(item: $openArticle) { article in
                ArticleView(article: article)
            }
            .sheet(item: $alertToReport) { alert in
                ReportView(alert: alert, sendsRightAway: true) {
                    protection.markReported(alert)
                }
            }
            .onChange(of: threatToReport, initial: true) {
                guard let threatToReport else { return }
                alertToReport = protection.alert(threatToReport)
                self.threatToReport = nil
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
                ProtectionStore.isAppOpen = scenePhase == .active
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

    private var blocking: some View {
        Section {
            Toggle("Block Illegal Sites", systemImage: "hand.raised.fill", isOn: Binding {
                protection.blocksIllegalSites
            } set: { blocks in
                Task { await protection.setBlocksIllegalSites(blocks) }
            })
        } footer: {
            Text(protection.blocksIllegalSites
                ? "Safari won't open a site that sells medicine illegally. Uses Screen Time."
                : "You get an alert, and the site stays open.")
        }
    }

    private var history: some View {
        Section("Recent Threats") {
            if protection.alerts.isEmpty {
                Label {
                    Text("No threats flagged yet")
                } icon: {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(.green)
                }
            } else {
                ForEach(protection.recentAlerts) { alert in
                    ThreatLink(
                        alert: alert,
                        markSafe: { alertToMarkSafe = alert },
                        delete: { protection.delete(alert) }
                    )
                    .id(alert.id)
                }
                NavigationLink("Show All Threats", value: ProtectionPage.allThreats)
                    .badge(protection.alerts.count)
            }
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
    ProtectionView(threatToReport: .constant(nil))
}
