import Foundation

/// One step from research to the pharmacy, as it happens in Italy.
struct JourneyStep: Identifiable {
    let id: Int
    let title: String
    let detail: String
    let responsible: String
    /// Set by law where a time limit exists.
    let duration: String?

    static let all = [
        JourneyStep(id: 1, title: "Studi clinici", detail: "Il farmaco viene provato su volontari, in più fasi, per capire se è sicuro ed efficace.", responsible: "Aziende e centri di ricerca", duration: nil),
        JourneyStep(id: 2, title: "Domanda all'EMA", detail: "L'azienda chiede all'Agenzia europea per i medicinali di valutare i risultati.", responsible: "EMA", duration: nil),
        JourneyStep(id: 3, title: "Parere del CHMP", detail: "Il comitato scientifico dell'EMA pesa benefici e rischi, e dà il suo parere.", responsible: "CHMP dell'EMA", duration: "Fino a 210 giorni"),
        JourneyStep(id: 4, title: "Autorizzazione europea", detail: "La Commissione europea autorizza il farmaco in tutta l'Unione.", responsible: "Commissione europea", duration: "Entro 67 giorni dal parere"),
        JourneyStep(id: 5, title: "Valutazione dell'AIFA", detail: "L'AIFA decide come il Servizio sanitario nazionale lo rimborsa, e a che prezzo.", responsible: "AIFA", duration: nil),
        JourneyStep(id: 6, title: "Gazzetta Ufficiale", detail: "La decisione dell'AIFA viene pubblicata: da quel giorno il farmaco può essere venduto in Italia.", responsible: "AIFA", duration: nil),
        JourneyStep(id: 7, title: "Prontuari regionali", detail: "Le Regioni lo inseriscono nei loro elenchi, per ospedali e farmacie.", responsible: "Regioni", duration: nil),
        JourneyStep(id: 8, title: "In farmacia o in ospedale", detail: "Arriva a chi ne ha bisogno, con la ricetta del medico quando serve.", responsible: "Farmacie e ospedali", duration: nil),
    ]
}
