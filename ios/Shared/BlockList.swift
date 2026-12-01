import Foundation

/// The illegal sites as a plain list in the app group: the content filter reads it, and can't open the store.
nonisolated enum BlockList {
    private static var url: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: ProtectionStore.appGroup)?
            .appending(path: "illegal-sites.json")
    }

    static func write(_ sites: Set<String>) {
        guard let url, let data = try? JSONEncoder().encode(sites.sorted()) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static func read() -> Set<String> {
        guard let url, let data = try? Data(contentsOf: url) else { return [] }
        return Set((try? JSONDecoder().decode([String].self, from: data)) ?? [])
    }

    /// A site and every address under it, like shop.example.com for example.com.
    static func blocks(_ host: String, in sites: Set<String>) -> Bool {
        let host = host.lowercased()
        return sites.contains(host) || sites.contains { host.hasSuffix("." + $0) }
    }
}
