import Foundation

/// AIFA's medicines and the authorised online sellers, bundled with the app.
nonisolated struct OfficialLists: Sendable {
    struct Brand: Sendable {
        let supply: Supply
        let ingredients: String
    }

    static let bundled = OfficialLists(bundle: resources)

    let brands: [String: Brand]
    let ingredients: [String: Supply]
    let sellers: Set<String>

    init(brands: [String: Brand], ingredients: [String: Supply], sellers: Set<String>) {
        self.brands = brands
        self.ingredients = ingredients
        self.sellers = sellers
    }

    private init(bundle: Bundle) {
        let medicines = Self.decode(MedicinesFile.self, from: "medicines", in: bundle)
        brands = (medicines?.brands ?? [:]).compactMapValues { entry in
            guard entry.count == 2, let supply = Supply(rawValue: entry[0]) else { return nil }
            return Brand(supply: supply, ingredients: entry[1])
        }
        ingredients = (medicines?.ingredients ?? [:]).compactMapValues(Supply.init(rawValue:))
        sellers = Set(Self.decode(SellersFile.self, from: "sellers", in: bundle)?.hosts ?? [])
    }

    private static var resources: Bundle {
        #if SWIFT_PACKAGE
        .module
        #else
        .main
        #endif
    }

    private static func decode<File: Decodable>(_ type: File.Type, from name: String, in bundle: Bundle) -> File? {
        guard let url = bundle.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

private nonisolated struct MedicinesFile: Decodable {
    let brands: [String: [String]]
    let ingredients: [String: String]
}

private nonisolated struct SellersFile: Decodable {
    let hosts: [String]
}
