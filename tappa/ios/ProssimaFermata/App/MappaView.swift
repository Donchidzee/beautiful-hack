import SwiftUI
import MapKit

/// «Studi sulla mappa»: the EMA trial map's idea in Tappa's words. One field (the illness, prefilled from the
/// onboarding), «solo studi che cercano pazienti», the totals, a map with yellow (looking for patients) and dark blue
/// dots; a dot opens the studies there with their official page and «Manda al tuo medico». Never a title, a sponsor
/// or a hospital's name; whether a study fits is the doctor's call.
struct MappaView: View {
    @EnvironmentObject private var mappa: MappaStudi
    @EnvironmentObject private var profili: ProfiloStore
    @State private var scelto: LuogoStudi?
    /// Italy first (the people who use Tappa live here); pinch out for Europe and the world.
    @State private var posizione: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 42.0, longitude: 12.6), span: MKCoordinateSpan(latitudeDelta: 11, longitudeDelta: 11)))
    @FocusState private var campoAttivo: Bool
    /// Suggestions while typing (like the EMA map); hidden right after one is chosen or a search starts.
    @State private var suggerimenti: [Suggerimento] = []
    @State private var appenaScelto = false

    static let giallo = Color(red: 0.96, green: 0.77, blue: 0.0)
    static let blu = Color(red: 0.10, green: 0.17, blue: 0.42)

    private var t: MappaTesti { mappa.testi }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                pannello.background(CalmaSfondo().tavolozza(.cielo))
                ZStack(alignment: .bottomLeading) {
                    carta
                    legenda.padding(10)
                    if mappa.cercando {
                        HStack(spacing: 10) {
                            VoltoTappa(umore: .pensiero).frame(width: 36, height: 36)
                            Text(t.caricamento).font(.body.bold())
                            ProgressView()
                        }
                        .padding(12)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                Avvertenza(compatta: true).padding(.horizontal).padding(.vertical, 6)
            }
            .navigationTitle(t.titolo)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $scelto) { DettaglioLuogo(luogo: $0, testi: t) }
            .onAppear {
                if mappa.testo.isEmpty, let malattia = profili.profilo.malattia { mappa.testo = malattia }
            }
            .task {
                // -scriviMappa "Vate": types in the field as a person would, to check the suggestions (demo and tests).
                guard let scritto = UserDefaults.standard.string(forKey: "scriviMappa"), !scritto.isEmpty else { return }
                campoAttivo = true
                try? await Task.sleep(for: .milliseconds(600))
                mappa.testo = scritto
            }
        }
    }

    private var pannello: some View {
        VStack(alignment: .leading, spacing: 10) {
            if mappa.esito == nil {
                Text(t.intro).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                TextField(t.esempio, text: $mappa.testo)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.search)
                    .focused($campoAttivo)
                    .onSubmit { suggerimenti = []; mappa.cerca() }
                    .accessibilityLabel(t.campo)
                    .onChange(of: mappa.testo) { _, nuovo in
                        if appenaScelto { appenaScelto = false; suggerimenti = []; return }
                        suggerimenti = campoAttivo ? Suggerimenti.shared.suggerisci(nuovo) : []
                    }
                Button {
                    campoAttivo = false
                    suggerimenti = []
                    mappa.cerca()
                } label: {
                    Label(t.cerca, systemImage: "magnifyingglass").labelStyle(.iconOnly).font(.title3).frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(.tappaCorpo)
                .accessibilityLabel(t.cerca)
                .disabled(mappa.testo.trimmingCharacters(in: .whitespaces).isEmpty || mappa.cercando)
            }
            if !suggerimenti.isEmpty { elencoSuggerimenti }
            Toggle(t.soloAperti, isOn: $mappa.soloAperti)
                .font(.subheadline)
                .tint(.tappaCorpo)
                .onChange(of: mappa.soloAperti) { _, _ in if mappa.esito != nil { mappa.cerca() } }
            if let e = mappa.esito {
                HStack(spacing: 24) {
                    totale(t.studi, e.studi)
                    totale(t.centri, e.centri)
                    Spacer()
                }
                if let termine = mappa.termine {
                    Text(t.cercato.replacingOccurrences(of: "{inglese}", with: termine)).font(.caption).foregroundStyle(.secondary)
                }
            }
            if let m = mappa.messaggio {
                Text(m).font(.subheadline.bold()).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding()
    }

    /// The dropdown under the field: the Italian name, and the synonym that matched in smaller text.
    private var elencoSuggerimenti: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(suggerimenti) { s in
                Button {
                    appenaScelto = true
                    mappa.testo = s.nome
                    suggerimenti = []
                    campoAttivo = false
                    mappa.cerca(s.nome, inglese: s.inglese)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.nome).font(.body).foregroundStyle(.primary).multilineTextAlignment(.leading)
                        if let sinonimo = s.sinonimo {
                            Text(t.ancheDetto.replacingOccurrences(of: "{sinonimo}", with: sinonimo))
                                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if s.id != suggerimenti.last?.id { Divider().padding(.leading, 12) }
            }
            Text(t.suggerimentiFonte).font(.caption2).foregroundStyle(.secondary).padding(.horizontal, 12).padding(.vertical, 6)
        }
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.systemBackground)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.secondary.opacity(0.3)))
        .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(t.suggerimentiAiuto): \(suggerimenti.count)")
    }

    private func totale(_ etichetta: String, _ n: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(etichetta).font(.caption)
            Text("\(n)").font(.title2.bold()).foregroundStyle(MappaView.blu)
        }
        .accessibilityElement(children: .combine)
    }

    private var carta: some View {
        Map(position: $posizione) {
            ForEach(mappa.esito?.luoghi ?? []) { l in
                Annotation(l.nome, coordinate: l.coordinate, anchor: .center) {
                    Button { scelto = l } label: { Punto(luogo: l) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(etichetta(l))
                        .accessibilityValue(l.aperto ? t.legendaAperto : t.legendaAltro)
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .mapControls { MapCompass(); MapScaleView() }
    }

    private func etichetta(_ l: LuogoStudi) -> String {
        let quanti: String = l.studi.count == 1 ? t.unoQui : t.tantiQui.replacingOccurrences(of: "{n}", with: String(l.studi.count))
        return l.nome + ", " + l.paese + ": " + quanti
    }

    private var legenda: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label { Text(t.legendaAperto) } icon: { Circle().fill(MappaView.giallo).overlay(Circle().stroke(.black.opacity(0.6))).frame(width: 14, height: 14) }
            Label { Text(t.legendaAltro) } icon: { Circle().fill(MappaView.blu).frame(width: 14, height: 14) }
        }
        .font(.caption)
        .padding(10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// A dot: yellow if a study there looks for patients; bigger with more studies; a whole country shows its number.
private struct Punto: View {
    let luogo: LuogoStudi
    var body: some View {
        let lato = min(40, 16 + CGFloat(luogo.studi.count) * 2) + (luogo.tuttoIlPaese ? 8 : 0)
        ZStack {
            Circle().fill(luogo.aperto ? MappaView.giallo : MappaView.blu)
            Circle().stroke(luogo.aperto ? Color.black.opacity(0.7) : Color.white, lineWidth: 1.5)
            if luogo.tuttoIlPaese || luogo.studi.count > 1 {
                Text("\(luogo.studi.count)").font(.caption2.bold()).foregroundStyle(luogo.aperto ? .black : .white)
            }
        }
        .frame(width: lato, height: lato)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// The studies at one place: code and registry, status, phase, condition, ages, start; the official page and
/// «Manda al tuo medico». Then the doctor, privacy, sources and the 112.
private struct DettaglioLuogo: View {
    let luogo: LuogoStudi
    let testi: MappaTesti
    @Environment(\.dismiss) private var chiudi

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(luogo.studi.count == 1 ? testi.unoQui : testi.tantiQui.replacingOccurrences(of: "{n}", with: "\(luogo.studi.count)"))
                        .font(.headline)
                    if luogo.tuttoIlPaese {
                        Text(testi.paeseNota.replacingOccurrences(of: "{paese}", with: luogo.paese)).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                ForEach(luogo.studi.sorted { $0.aperto && !$1.aperto }) { s in
                    Section { scheda(s) }
                }
                Section {
                    Label(testi.medico, systemImage: "stethoscope").font(.subheadline)
                    Text(testi.privacy).font(.caption).foregroundStyle(.secondary)
                    ForEach(testi.fonti, id: \.url) { f in Text("Fonte: \(f.nome)").font(.caption).foregroundStyle(.secondary) }
                    Avvertenza()
                }
            }
            .navigationTitle(luogo.tuttoIlPaese ? luogo.paese : "\(luogo.nome), \(luogo.paese)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Chiudi") { chiudi() } } }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private func scheda(_ s: StudioMappa) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(s.codice).font(.headline.monospacedDigit())
                Spacer()
                Text(s.fonte).font(.caption).foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                Circle().fill(s.aperto ? MappaView.giallo : MappaView.blu).frame(width: 12, height: 12)
                Text(s.stato).font(.subheadline.bold())
            }
            .accessibilityElement(children: .combine)
            riga(testi.fase, s.fase)
            riga(testi.condizione, s.condizione)
            riga(testi.eta, s.eta)
            riga(testi.inizio, s.inizio)
            // No link to the study (Tappa never directs to a specific therapy): the code and the registry, for the doctor.
            ShareLink(item: testi.messaggioMedico
                .replacingOccurrences(of: "{registro}", with: testi.registri[s.fonte] ?? s.fonte)
                .replacingOccurrences(of: "{codice}", with: s.codice)
                .replacingOccurrences(of: "{luogo}", with: luogo.tuttoIlPaese ? luogo.paese : "\(luogo.nome) (\(luogo.paese))")) {
                Label(testi.condividi, systemImage: "paperplane.fill").frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.borderedProminent).tint(.tappaCorpo)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func riga(_ etichetta: String, _ valore: String) -> some View {
        if !valore.isEmpty {
            VStack(alignment: .leading, spacing: 1) {
                Text(etichetta).font(.caption).foregroundStyle(.secondary)
                Text(valore).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
