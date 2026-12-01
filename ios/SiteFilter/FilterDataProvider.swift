import Foundation
import NetworkExtension
import Synchronization

/// Sees the address of every page any browser or app loads, and drops the ones FarmacoSicuro found illegal,
/// before they load. The screen reader decides which sites those are: this filter only reads the list.
final class FilterDataProvider: NEFilterDataProvider {
    private struct Cache {
        var sites: Set<String> = []
        var readDate = Date.distantPast
    }

    /// The list changes only when a threat is found or taken off the history: it's read again at most this often.
    private static let refreshInterval: TimeInterval = 2

    private let cache = Mutex(Cache())

    override func startFilter(completionHandler: @escaping (Error?) -> Void) {
        completionHandler(nil)
    }

    override func stopFilter(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        completionHandler()
    }

    override func handleNewFlow(_ flow: NEFilterFlow) -> NEFilterNewFlowVerdict {
        guard let host = flow.url?.host() ?? (flow as? NEFilterSocketFlow)?.remoteHostname else { return .allow() }
        return BlockList.blocks(host, in: sites) ? .drop() : .allow()
    }

    private var sites: Set<String> {
        cache.withLock { cache in
            if Date.now.timeIntervalSince(cache.readDate) > Self.refreshInterval {
                cache.sites = BlockList.read()
                cache.readDate = .now
            }
            return cache.sites
        }
    }
}
