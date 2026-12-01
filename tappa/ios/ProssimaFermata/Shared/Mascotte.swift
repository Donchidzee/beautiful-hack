import SwiftUI

extension Color {
    static let tappaCorpo = Color(red: 0x0E / 255, green: 0x7C / 255, blue: 0x66 / 255)
    /// Green for text and outlines: AA (4.5:1) on white, on the light green tint and on dark backgrounds.
    static let tappaTesto = Color(UIColor { t in
        if t.userInterfaceStyle == .dark { return UIColor(red: 0x34 / 255, green: 0xC3 / 255, blue: 0xA2 / 255, alpha: 1) }
        return t.accessibilityContrast == .high ? UIColor(red: 0x07 / 255, green: 0x4D / 255, blue: 0x3F / 255, alpha: 1)
                                                : UIColor(red: 0x0B / 255, green: 0x6A / 255, blue: 0x57 / 255, alpha: 1)
    })
    static let tappaCorpoChiaro = Color(red: 0x14 / 255, green: 0xA0 / 255, blue: 0x85 / 255)
    static let tappaScuro = Color(red: 0x1F / 255, green: 0x29 / 255, blue: 0x37 / 255)
    static let tappaGuance = Color(red: 0xF7 / 255, green: 0xA1 / 255, blue: 0xA1 / 255)
    static let tappaGrigio = Color(red: 0x37 / 255, green: 0x41 / 255, blue: 0x51 / 255)
    static let lineaFutura = Color(red: 0xCB / 255, green: 0xD5 / 255, blue: 0xE1 / 255)
}

enum Umore: String { case pensiero, attesa, viaggio, festa }

/// «Tappa»: an original character, a small round metro car seen from the front. Drawn in code, so it scales from the
/// Dynamic Island (22 pt) to the app (90 pt) and needs no image assets.
struct MascotteView: View {
    var umore: Umore = .attesa

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            let tratto = max(1, s * 0.035)
            ZStack {
                Pantografo()
                    .stroke(Color.tappaGrigio, style: StrokeStyle(lineWidth: tratto, lineCap: .round, lineJoin: .round))
                    .frame(width: s * 0.36, height: s * 0.16)
                    .offset(y: -s * 0.40)
                HStack(spacing: s * 0.30) {
                    Circle().fill(Color.tappaGrigio).frame(width: s * 0.16, height: s * 0.16)
                    Circle().fill(Color.tappaGrigio).frame(width: s * 0.16, height: s * 0.16)
                }
                .offset(y: s * 0.36)
                RoundedRectangle(cornerRadius: s * 0.24, style: .continuous)
                    .fill(LinearGradient(colors: [.tappaCorpoChiaro, .tappaCorpo], startPoint: .top, endPoint: .bottom))
                    .frame(width: s * 0.84, height: s * 0.68)
                    .offset(y: s * 0.02)
                HStack(spacing: s * 0.08) {
                    Occhio(umore: umore, s: s)
                    Occhio(umore: umore, s: s)
                }
                .offset(y: -s * 0.08)
                HStack(spacing: s * 0.46) {
                    Ellipse().fill(Color.tappaGuance).frame(width: s * 0.11, height: s * 0.06)
                    Ellipse().fill(Color.tappaGuance).frame(width: s * 0.11, height: s * 0.06)
                }
                .offset(y: s * 0.13)
                Sorriso(ampio: umore == .festa)
                    .stroke(Color.tappaScuro, style: StrokeStyle(lineWidth: tratto, lineCap: .round))
                    .frame(width: s * (umore == .festa ? 0.24 : 0.16), height: s * 0.06)
                    .offset(y: s * 0.17)
                Capsule().fill(Color.white.opacity(0.28)).frame(width: s * 0.5, height: s * 0.035).offset(y: s * 0.29)
                if umore == .viaggio {
                    VStack(spacing: s * 0.05) {
                        ForEach(0..<3, id: \.self) { _ in
                            Capsule().fill(Color.tappaGrigio.opacity(0.5)).frame(width: s * 0.10, height: s * 0.025)
                        }
                    }
                    .offset(x: -s * 0.50, y: s * 0.02)
                }
            }
            .frame(width: s, height: s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel("Tappa, la mascotte")
    }
}

private struct Occhio: View {
    let umore: Umore
    let s: CGFloat

    var body: some View {
        let su = umore == .pensiero
        ZStack {
            RoundedRectangle(cornerRadius: s * 0.07, style: .continuous).fill(Color.white)
                .frame(width: s * 0.26, height: s * 0.24)
            if umore == .festa {
                OcchioFelice()
                    .stroke(Color.tappaScuro, style: StrokeStyle(lineWidth: max(1, s * 0.035), lineCap: .round))
                    .frame(width: s * 0.12, height: s * 0.05)
            } else {
                Circle().fill(Color.tappaScuro).frame(width: s * 0.10, height: s * 0.10)
                    .offset(x: su ? s * 0.03 : 0, y: su ? -s * 0.04 : s * 0.01)
                Circle().fill(Color.white).frame(width: s * 0.03, height: s * 0.03)
                    .offset(x: (su ? s * 0.03 : 0) + s * 0.02, y: (su ? -s * 0.04 : s * 0.01) - s * 0.02)
            }
        }
    }
}

private struct Pantografo: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.move(to: CGPoint(x: r.midX - r.width * 0.25, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX + r.width * 0.12, y: r.midY))
        p.addLine(to: CGPoint(x: r.midX - r.width * 0.08, y: r.maxY))
        return p
    }
}

private struct Sorriso: Shape {
    let ampio: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY),
                       control: CGPoint(x: r.midX, y: r.maxY + r.height * (ampio ? 1.6 : 0.8)))
        return p
    }
}

private struct OcchioFelice: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY - r.height))
        return p
    }
}

/// The road of a cure as a metro line: done stops filled, the current one bigger, the next ones grey.
struct LineaOrizzontale: View {
    let totale: Int
    let attuale: Int
    var margine: CGFloat = 9

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let y = g.size.height / 2
            let passo = totale > 1 ? (w - 2 * margine) / CGFloat(totale - 1) : 0
            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: margine, y: y)); p.addLine(to: CGPoint(x: w - margine, y: y))
                }.stroke(Color.lineaFutura, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                Path { p in
                    p.move(to: CGPoint(x: margine, y: y)); p.addLine(to: CGPoint(x: margine + passo * CGFloat(attuale), y: y))
                }.stroke(Color.tappaCorpoChiaro, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                ForEach(0..<totale, id: \.self) { i in
                    Circle()
                        .fill(i <= attuale ? Color.tappaCorpoChiaro : Color.lineaFutura)
                        .overlay(Circle().stroke(Color.white, lineWidth: i == attuale ? 3 : 1.5))
                        .frame(width: i == attuale ? 16 : 10, height: i == attuale ? 16 : 10)
                        .position(x: margine + passo * CGFloat(i), y: y)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Fermata \(attuale + 1) di \(totale)")
    }
}

/// The four steps of a cure, like a parcel tracker: the mascot stands on the current one, labels underneath.
struct PassiBar: View {
    let passi: [PassoInfo]
    let attuale: Int
    var chiaro = false           // white text on the dark lock screen
    var mascotte: CGFloat = 34

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let margine: CGFloat = 40
            let n = passi.count
            let passo = n > 1 ? (w - 2 * margine) / CGFloat(n - 1) : 0
            let yLinea = mascotte + 12
            let corrente = min(max(attuale, 0), n - 1)
            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: margine, y: yLinea)); p.addLine(to: CGPoint(x: w - margine, y: yLinea))
                }.stroke(Color.lineaFutura, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                Path { p in
                    p.move(to: CGPoint(x: margine, y: yLinea)); p.addLine(to: CGPoint(x: margine + passo * CGFloat(corrente), y: yLinea))
                }.stroke(Color.tappaCorpoChiaro, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                ForEach(0..<n, id: \.self) { i in
                    Circle()
                        .fill(i <= corrente ? Color.tappaCorpoChiaro : Color.lineaFutura)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        .frame(width: 14, height: 14)
                        .position(x: margine + passo * CGFloat(i), y: yLinea)
                    Text(passi[i].breve)
                        .font(.footnote.weight(i == corrente ? .bold : .regular))
                        .foregroundStyle(chiaro ? Color.white.opacity(i == corrente ? 1 : 0.7) : (i == corrente ? Color.primary : Color.secondary))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: 2 * margine)
                        .position(x: margine + passo * CGFloat(i), y: yLinea + 20)
                }
                MascotteView(umore: Umore(rawValue: passi[corrente].umore) ?? .attesa)
                    .frame(width: mascotte, height: mascotte)
                    .position(x: margine + passo * CGFloat(corrente), y: mascotte / 2)
            }
        }
        .frame(height: mascotte + 44)
        .accessibilityElement()
        .accessibilityLabel("Passo \(min(max(attuale, 0), passi.count - 1) + 1) di \(passi.count): \(passi[min(max(attuale, 0), passi.count - 1)].titolo)")
    }
}
