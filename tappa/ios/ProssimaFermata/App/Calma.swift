import SwiftUI

// MARK: - Pastel worlds and liquid glass

/// Each part of the app has its own pastel world: three colours for the aurora and an accent for buttons, glass tint
/// and the top half of the capsule eyes. Text stays deep-teal ink everywhere.
struct Tavolozza: Equatable {
    let c1: Color, c2: Color, c3: Color, accento: Color
    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }
    /// La tua cura: mint and aqua.
    static let menta = Tavolozza(c1: rgb(0.80, 0.92, 0.98), c2: rgb(0.84, 0.96, 0.90), c3: rgb(0.58, 0.88, 0.86), accento: rgb(0.05, 0.49, 0.40))
    /// Il viaggio: peach, apricot and rose.
    static let pesca = Tavolozza(c1: rgb(1.00, 0.91, 0.86), c2: rgb(1.00, 0.86, 0.84), c3: rgb(0.99, 0.80, 0.66), accento: rgb(0.76, 0.33, 0.27))
    /// Domande: lavender and periwinkle.
    static let lavanda = Tavolozza(c1: rgb(0.90, 0.89, 0.99), c2: rgb(0.85, 0.89, 1.00), c3: rgb(0.80, 0.76, 0.96), accento: rgb(0.38, 0.32, 0.70))
    /// Studi: sky and aqua.
    static let cielo = Tavolozza(c1: rgb(0.83, 0.92, 1.00), c2: rgb(0.79, 0.94, 0.96), c3: rgb(0.66, 0.84, 0.98), accento: rgb(0.10, 0.40, 0.66))
    /// Respira: aqua and lavender.
    static let acqua = Tavolozza(c1: rgb(0.81, 0.95, 0.95), c2: rgb(0.87, 0.90, 0.99), c3: rgb(0.62, 0.90, 0.88), accento: rgb(0.05, 0.49, 0.40))
    /// Benvenuto: blush, peach and mint.
    static let alba = Tavolozza(c1: rgb(1.00, 0.91, 0.91), c2: rgb(0.86, 0.96, 0.91), c3: rgb(1.00, 0.88, 0.79), accento: rgb(0.05, 0.49, 0.40))
}
private struct ChiaveTavolozza: EnvironmentKey { static let defaultValue = Tavolozza.menta }
extension EnvironmentValues {
    var tavolozza: Tavolozza { get { self[ChiaveTavolozza.self] } set { self[ChiaveTavolozza.self] = newValue } }
}
extension View {
    func tavolozza(_ t: Tavolozza) -> some View { environment(\.tavolozza, t) }
}

/// Liquid glass (iOS 26) for cards, rows and boxes, lightly tinted with the section's accent; «pieno» is the solid
/// accent glass of a main action. Before iOS 26: frosted material with a thin light edge.
struct Vetro<Forma: Shape>: ViewModifier {
    let forma: Forma
    var pieno = false
    @Environment(\.tavolozza) private var tav
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(pieno ? .regular.tint(tav.accento).interactive() : .regular.tint(tav.accento.opacity(0.07)).interactive(), in: forma)
        } else if pieno {
            content.background(tav.accento, in: forma)
        } else {
            content.background(.ultraThinMaterial, in: forma).overlay(forma.stroke(.white.opacity(0.65), lineWidth: 1))
        }
    }
}
extension View {
    func vetro<Forma: Shape>(_ forma: Forma, pieno: Bool = false) -> some View { modifier(Vetro(forma: forma, pieno: pieno)) }
}

extension Color {
    /// Text on the light calm ground: a deep teal ink, strong contrast without black.
    static let inchiostro = Color(red: 0.06, green: 0.23, blue: 0.27)
}

// MARK: - Calm motion: one gentle entrance per screen, soft presses, a button that breathes

/// A screen's pieces arrive one after the other, once: a fade with a slight rise while a soft blur clears.
/// With «Riduci movimento», a plain fade.
struct Entrata: ViewModifier {
    let ordine: Int
    @State private var visibile = false
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    func body(content: Content) -> some View {
        content
            .opacity(visibile ? 1 : 0)
            .offset(y: visibile || riduciMovimento ? 0 : 14)
            .blur(radius: visibile || riduciMovimento ? 0 : 6)
            .onAppear {
                guard !visibile else { return }
                withAnimation(.easeOut(duration: riduciMovimento ? 0.3 : 0.85).delay(Double(ordine) * 0.1)) { visibile = true }
            }
    }
}
extension View {
    func entrata(_ ordine: Int = 0) -> some View { modifier(Entrata(ordine: ordine)) }
}

/// A soft press for tiles and rows: they sink a little and come back.
struct PressioneCalma: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: configuration.isPressed)
    }
}

/// The one main action of a screen: teal, large, with a glow that follows the breath and a soft haptic.
struct BottoneCalmo: View {
    let titolo: String
    var azione: () -> Void
    @State private var tocchi = 0
    @Environment(\.tavolozza) private var tav
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    var body: some View {
        Button { tocchi += 1; azione() } label: {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: riduciMovimento)) { ctx in
                let r = riduciMovimento ? 0.4 : Respiro.valore(Respiro.tempo(ctx.date))
                Text(titolo)
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .vetro(Capsule(), pieno: true)
                    .shadow(color: tav.accento.opacity(0.16 + 0.16 * r), radius: 8 + 10 * r, y: 4)
            }
        }
        .buttonStyle(PressioneCalma())
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: tocchi)
    }
}

/// The breathing rhythm shared by every calm animation: 4 seconds in, 6 out (about 6 breaths a minute).
/// All views read the same clock, so the background, the road and Tappa breathe together.
enum Respiro {
    static let inspira = 4.0, espira = 6.0
    static var ciclo: Double { inspira + espira }
    static var adesso: Double { Date.now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000) }
    static func tempo(_ d: Date) -> Double { d.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000) }
    /// 0 = empty lungs, 1 = full, eased so the change never feels sudden.
    static func valore(_ t: Double) -> Double {
        let p = t.truncatingRemainder(dividingBy: ciclo)
        let morbido = { (x: Double) in 0.5 - 0.5 * cos(.pi * x) }
        return p < inspira ? morbido(p / inspira) : 1 - morbido((p - inspira) / espira)
    }
    static func staInspirando(_ t: Double) -> Bool { t.truncatingRemainder(dividingBy: ciclo) < inspira }
}

/// The calm, moving background (Metal). With «Riduci movimento» it becomes a still gradient.
struct CalmaSfondo: View {
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    @Environment(\.tavolozza) private var tav
    var body: some View {
        Group {
            if riduciMovimento {
                LinearGradient(colors: [tav.c1, tav.c3],
                               startPoint: .top, endPoint: .bottom)
            } else {
                TimelineView(.animation) { ctx in
                    let t = Respiro.tempo(ctx.date)
                    GeometryReader { g in
                        Rectangle().fill(.black)
                            .colorEffect(ShaderLibrary.calma(.float2(g.size), .float(Float(t)), .float(Float(Respiro.valore(t))),
                                                            .color(tav.c1), .color(tav.c2), .color(tav.c3)))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Tappa drawn in Metal: breathes with the screen, floats, blinks, looks around slowly; smiling eyes for good news.
struct TappaViva: View {
    var felice = false
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento

    var body: some View {
        TimelineView(.animation(paused: riduciMovimento)) { ctx in
            let t = Respiro.tempo(ctx.date)
            GeometryReader { g in
                Rectangle().fill(.white)
                    .colorEffect(ShaderLibrary.tappaViva(.float2(g.size), .float(Float(t)),
                                                         .float(riduciMovimento ? 0.5 : Float(Respiro.valore(t))),
                                                         .float(felice ? 1 : 0), .float(riduciMovimento ? 0 : 1)))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Tappa")
    }
}

/// Where the eyes look, eased: 0.9 s from where they were to where they now look. Shared by the eyes and the screen.
@MainActor final class Sguardo: ObservableObject {
    private var da = CGPoint.zero, verso = CGPoint.zero, cambiato = Date.distantPast
    func dove(_ ora: Date) -> CGPoint {
        let k = min(1, max(0, ora.timeIntervalSince(cambiato) / 0.9)), e = 0.5 - 0.5 * cos(.pi * k)
        return CGPoint(x: da.x + (verso.x - da.x) * e, y: da.y + (verso.y - da.y) * e)
    }
    func guarda(_ punto: CGPoint) { let ora = Date.now; da = dove(ora); verso = punto; cambiato = ora }
    /// The whole screen guides the eyes: they follow the finger, then come back to you.
    func seguiDito(in area: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { [weak self] v in
                self?.guarda(CGPoint(x: max(-1, min(1, v.location.x / area.width * 2 - 1)), y: max(-1, min(1, v.location.y / area.height * 2 - 1))))
            }
            .onEnded { [weak self] _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self?.guarda(.zero) } }
    }
}

/// Two small eyes that keep you company: they blink like a person, rest on you, and turn toward your finger.
struct OcchiView: View {
    @ObservedObject var sguardo: Sguardo
    var umore: Float = 0
    @Environment(\.tavolozza) private var tav
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento

    var body: some View {
        GeometryReader { g in
            TimelineView(.animation(paused: riduciMovimento)) { ctx in
                let t = Respiro.tempo(ctx.date)
                let s = sguardo.dove(ctx.date)
                Rectangle().fill(.white)
                    .colorEffect(ShaderLibrary.occhi(.float2(g.size), .float(Float(t)),
                                                     .float(riduciMovimento ? 0.5 : Float(Respiro.valore(t))),
                                                     .float2(Float(s.x), Float(s.y)), .float(riduciMovimento ? 0 : 1), .float(umore),
                                                     .color(tav.accento)))
            }
        }
        .aspectRatio(1.7, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Gli occhi di Tappa, qui con te")
    }
}

/// The halo around the eyes: a ring of light and small rays that drift outward (Metal). Still with «Riduci movimento».
struct Aureola: View {
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    var body: some View {
        TimelineView(.animation(paused: riduciMovimento)) { ctx in
            let t = Respiro.tempo(ctx.date)
            GeometryReader { g in
                Rectangle().fill(.white)
                    .colorEffect(ShaderLibrary.aureola(.float2(g.size), .float(Float(t)),
                                                       .float(riduciMovimento ? 0.5 : Float(Respiro.valore(t))), .float(riduciMovimento ? 0 : 1)))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Tappa's face everywhere in the app: the companion eyes, with a mood. Small sizes sit on a soft round bubble so
/// they read as a face on any background; big sizes float freely. Claudia's drawn mascot stays for the lock screen.
struct VoltoTappa: View {
    var umore: Umore = .attesa
    @StateObject private var sguardo = Sguardo()
    private var codice: Float { umore == .festa ? 1 : (umore == .pensiero ? 2 : 0) }

    var body: some View {
        GeometryReader { g in
            let lato = min(g.size.width, g.size.height)
            ZStack {
                if lato < 80 {
                    Color.clear.vetro(Circle())
                    OcchiView(sguardo: sguardo, umore: codice).frame(width: lato * 0.78)
                } else {
                    Aureola()
                    OcchiView(sguardo: sguardo, umore: codice).frame(width: lato * 0.62)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// «Respira con Tappa»: only Tappa, the breath, and one quiet line for whoever needs a person.
struct RespiraView: View {
    @Environment(\.dismiss) private var chiudi
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    @State private var aiuto = false

    var body: some View {
        GeometryReader { area in
        ZStack {
            CalmaSfondo()
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button { chiudi() } label: { Image(systemName: "xmark").font(.headline) }
                        .buttonStyle(.plain).foregroundStyle(Color.inchiostro)
                        .frame(width: 44, height: 44).background(.white.opacity(0.55), in: Circle())
                        .accessibilityLabel("Chiudi")
                }
                Spacer()
                ZStack {
                    Aureola().frame(width: 300)
                    OcchiView(sguardo: sguardo).frame(width: 150)
                }
                .entrata(0)
                TimelineView(.animation(paused: riduciMovimento)) { ctx in
                    let t = Respiro.tempo(ctx.date)
                    let dentro = riduciMovimento || Respiro.staInspirando(t)
                    Text(riduciMovimento ? "Inspira per 4 secondi,\nespira per 6." : (dentro ? "Inspira…" : "Espira…"))
                        .font(.system(size: riduciMovimento ? 28 : 42, weight: .semibold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.inchiostro)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 1.2), value: dentro)
                        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.45), trigger: dentro)
                        .padding(.top, 28)
                        .accessibilityLabel("Respira con Tappa: inspira per 4 secondi, espira per 6.")
                }
                Spacer()
                if aiuto {
                    VStack(spacing: 10) {
                        Link(destination: URL(string: "tel:+390223272327")!) {
                            Label("Telefono Amico · 02 2327 2327", systemImage: "phone.fill").frame(maxWidth: .infinity, minHeight: 50)
                        }
                        .buttonStyle(.plain).foregroundStyle(.white).vetro(Capsule(), pieno: true)
                        Text("Ti ascolta una persona, tutti i giorni dalle 9 a mezzanotte.").font(.footnote).foregroundStyle(Color.inchiostro.opacity(0.8))
                        Link(destination: URL(string: "tel:112")!) {
                            Label("In emergenza: 112", systemImage: "staroflife.fill").frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered).tint(Color.inchiostro)
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else {
                    Button { withAnimation(.easeInOut(duration: 0.6)) { aiuto = true } } label: {
                        Text("Vuoi parlare con qualcuno?").font(.body.weight(.medium)).frame(minHeight: 44)
                    }
                    .buttonStyle(.plain).foregroundStyle(Color.inchiostro.opacity(0.85))
                }
            }
            .padding(24)
        }
        .contentShape(Rectangle())
        .simultaneousGesture(sguardo.seguiDito(in: area.size))
        }
        .preferredColorScheme(.light)
        .tavolozza(.acqua)
    }
    @StateObject private var sguardo = Sguardo()
}
