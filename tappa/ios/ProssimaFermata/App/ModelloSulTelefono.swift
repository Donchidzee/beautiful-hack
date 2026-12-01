import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// What the person is asking about, understood on the phone: the illness in their words and in the registries' English.
struct MalattiaCapita { let malattia: String; let inglese: String; let ingleseGenerale: String; let italianoGenerale: String }

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable
struct MalattiaCercata {
    @Guide(description: "Il nome della malattia o del disturbo, in italiano, come lo ha scritto la persona")
    var malattia: String
    @Guide(description: "Il termine medico inglese standard (MeSH) usato da ClinicalTrials.gov, per esempio multiple sclerosis, migraine disorders, cystic fibrosis")
    var inglese: String
    @Guide(description: "Una categoria medica più generale, in inglese, per allargare la ricerca")
    var ingleseGenerale: String
    @Guide(description: "La stessa categoria più generale, in italiano semplice")
    var italianoGenerale: String
}

@available(iOS 26.0, *)
@Generable
struct FarmaciaCercata {
    @Guide(description: "true se la persona cerca una farmacia o un farmacista, altrimenti false")
    var farmacia: Bool
    @Guide(description: "Il comune o la città che la persona scrive, come lo scrive; vuoto se non ne scrive uno")
    var luogo: String
    @Guide(description: "true se la persona vuole andarci a piedi, altrimenti false")
    var aPiedi: Bool
}
#endif

/// A pharmacy question in the person's own words: is it one, which town, on foot?
struct FarmaciaCapita { let farmacia: Bool; let luogo: String; let aPiedi: Bool }

/// The on-device language model (Apple Intelligence, iOS 26 or later). It only rephrases a note from the knowledge
/// base; the guards and the checks in Chatbot decide what can be shown. Without the model the note itself is shown.
enum ModelloSulTelefono {
    static var disponibile: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    /// Only extracts the illness's name (no advice, no diagnosis): the registry search uses it, nothing else.
    static func capisci(domanda: String) async -> MalattiaCapita? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), disponibile {
            let istruzioni = Contenuti.shared.ai.capisci
            do {
                let sessione = LanguageModelSession(instructions: istruzioni)
                let risposta = try await sessione.respond(to: domanda, generating: MalattiaCercata.self)
                let c = risposta.content
                return MalattiaCapita(malattia: c.malattia, inglese: c.inglese, ingleseGenerale: c.ingleseGenerale, italianoGenerale: c.italianoGenerale)
            } catch {
                return nil
            }
        }
        #endif
        return nil
    }

    /// Only reads the question: a pharmacy or not, the town written, on foot or not. Never advice, never a medicine.
    static func capisciFarmacia(domanda: String) async -> FarmaciaCapita? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), disponibile {
            do {
                let sessione = LanguageModelSession(instructions: Contenuti.shared.farmacie.capisci)
                let c = try await sessione.respond(to: domanda, generating: FarmaciaCercata.self).content
                return FarmaciaCapita(farmacia: c.farmacia, luogo: c.luogo.trimmingCharacters(in: .whitespacesAndNewlines), aPiedi: c.aPiedi)
            } catch {
                return nil
            }
        }
        #endif
        return nil
    }

    static func riformula(domanda: String, nota: String) async -> String? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let istruzioni = Contenuti.shared.ai.riformula
            do {
                let sessione = LanguageModelSession(instructions: istruzioni)
                let risposta = try await sessione.respond(to: "NOTA: \(nota)\n\nDOMANDA: \(domanda)")
                return risposta.content.trimmingCharacters(in: .whitespacesAndNewlines)
            } catch {
                return nil
            }
        }
        #endif
        return nil
    }
}
