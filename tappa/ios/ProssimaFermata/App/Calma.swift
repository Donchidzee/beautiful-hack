import SwiftUI

/// The breathing rhythm: 4 seconds in, 6 out (about 6 breaths a minute, a pace often used to calm down).
enum Respiro {
    static let inspira = 4.0, espira = 6.0
    static var ciclo: Double { inspira + espira }
    /// 0 = empty lungs, 1 = full, eased so the change never feels sudden.
    static func valore(_ t: Double) -> Double {
        let p = t.truncatingRemainder(dividingBy: ciclo)
        let morbido = { (x: Double) in 0.5 - 0.5 * cos(.pi * x) }
        return p < inspira ? morbido(p / inspira) : 1 - morbido((p - inspira) / espira)
    }
    static func staInspirando(_ t: Double) -> Bool { t.truncatingRemainder(dividingBy: ciclo) < inspira }
}

/// The calm, moving background (Metal shader). With «Riduci movimento» it becomes a still gradient.
struct CalmaSfondo: View {
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    private let inizio = Date()

    var body: some View {
        Group {
            if riduciMovimento {
                LinearGradient(colors: [Color(red: 0.05, green: 0.42, blue: 0.37), Color(red: 0.04, green: 0.20, blue: 0.24)],
                               startPoint: .top, endPoint: .bottom)
            } else {
                TimelineView(.animation) { ctx in
                    let t = ctx.date.timeIntervalSince(inizio)
                    GeometryReader { g in
                        Rectangle()
                            .fill(.black)
                            .colorEffect(ShaderLibrary.calma(.float2(g.size), .float(Float(t)), .float(Float(Respiro.valore(t)))))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// «Respira con Tappa»: a quiet minute for whoever is waiting, scared or tired. Not a therapy: a pause,
/// and the number of people who are there to listen.
struct RespiraView: View {
    @Environment(\.dismiss) private var chiudi
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    private let inizio = Date()

    var body: some View {
        ZStack {
            CalmaSfondo()
            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    Button("Chiudi") { chiudi() }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.white.opacity(0.18), in: Capsule())
                }
                Spacer()
                if riduciMovimento {
                    MascotteView(umore: .attesa).frame(width: 130, height: 130)
                    Text("Inspira piano per 4 secondi,\npoi espira per 6.")
                        .font(.title2.weight(.semibold)).multilineTextAlignment(.center).foregroundStyle(.white)
                } else {
                    TimelineView(.animation) { ctx in
                        let t = ctx.date.timeIntervalSince(inizio)
                        let r = Respiro.valore(t)
                        VStack(spacing: 28) {
                            MascotteView(umore: .attesa)
                                .frame(width: 130, height: 130)
                                .scaleEffect(0.88 + 0.18 * r)
                            Text(Respiro.staInspirando(t) ? "Inspira…" : "Espira…")
                                .font(.system(size: 40, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                                .contentTransition(.opacity)
                                .animation(.easeInOut(duration: 0.8), value: Respiro.staInspirando(t))
                                // A soft tap at each turn of the breath, so you can follow it with closed eyes.
                                .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: Respiro.staInspirando(t))
                        }
                    }
                    .accessibilityElement()
                    .accessibilityLabel("Respira con Tappa: inspira per 4 secondi, espira per 6.")
                }
                Text("Fai qualche respiro con Tappa.\nNon c'è fretta.")
                    .font(.title3).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.9))
                Spacer()
                VStack(alignment: .leading, spacing: 12) {
                    Text("Hai bisogno di parlare con qualcuno?").font(.headline)
                    Link(destination: URL(string: "tel:+390223272327")!) {
                        Label("Telefono Amico · 02 2327 2327", systemImage: "phone.fill").font(.body.weight(.semibold))
                    }
                    .tint(Color.tappaCorpoChiaro)
                    Text("Ti ascolta una persona, tutti i giorni dalle 9 a mezzanotte.").font(.footnote).foregroundStyle(.secondary)
                    Link(destination: URL(string: "tel:112")!) {
                        Label("In emergenza chiama il 112", systemImage: "staroflife.fill").font(.body.weight(.semibold))
                    }
                    .tint(.red)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
            }
            .padding(20)
        }
        .preferredColorScheme(.dark)
    }
}
