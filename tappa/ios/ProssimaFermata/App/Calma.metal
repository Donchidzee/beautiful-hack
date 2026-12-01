#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Shared rhythm: every animation here is slow and follows the breath (4 s in, 6 s out), passed in as «respiro» 0…1.

// ─────────────────────────────── helpers
static float hash21(float2 p) { p = fract(p * float2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
static float noise(float2 p) {
    float2 i = floor(p), f = fract(p); float2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + float2(1, 0)), u.x), mix(hash21(i + float2(0, 1)), hash21(i + float2(1, 1)), u.x), u.y);
}
static float fbm(float2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.02; a *= 0.5; } return v; }
static float sdRoundBox(float2 p, float2 b, float r) { float2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
static float sdSegment(float2 p, float2 a, float2 b) { float2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
static float fill(float d, float aa) { return 1.0 - smoothstep(-aa, aa, d); }
// Paint a colour over what is there (straight alpha in, straight alpha out).
static float4 over(float4 dst, float3 c, float a) { float oa = a + dst.a * (1.0 - a); float3 oc = (c * a + dst.rgb * dst.a * (1.0 - a)) / max(oa, 1e-4); return float4(oc, oa); }

// ─────────────────────────────── 1. the aurora background
[[ stitchable ]] half4 calma(float2 position, half4 color, float2 size, float time, float respiro, half4 c1, half4 c2, half4 c3) {
    float2 uv = position / size;
    float t = time * 0.035;
    float2 q = float2(uv.x * 1.4, uv.y);
    float m = fbm(q * 1.6 + float2(t, -t * 0.6)) * 0.65 + 0.35 * fbm(q * 3.1 - float2(t * 0.7, t * 0.4) + 7.0);
    float3 col = mix(float3(c1.rgb), float3(c2.rgb), smoothstep(0.25, 0.70, m));
    col = mix(col, float3(c3.rgb), smoothstep(0.55, 0.92, m) * 0.6);
    // liquid highlights: two slow soft blobs of light drifting across, like light through water
    for (int i = 0; i < 2; i++) {
        float2 c = float2(0.5 + 0.35 * sin(t * (1.3 + float(i)) + float(i) * 2.1), 0.35 + 0.30 * cos(t * (1.1 + 0.4 * float(i)) + float(i)));
        float d = distance(uv, c);
        col = mix(col, float3(1.0), exp(-d * d * 18.0) * 0.22);
    }
    float d = distance(uv, float2(0.5, 0.40));
    col = mix(col, float3(1.0), exp(-d * d * (6.5 - 3.0 * respiro)) * (0.16 + 0.20 * respiro));
    col *= 1.0 - 0.06 * pow(distance(uv, float2(0.5, 0.45)), 2.0);
    col += (hash21(position + fract(time)) - 0.5) * 0.010;
    return half4(half3(col), 1.0);
}

// ─────────────────────────────── 2. the road: done part glows, lights drift toward the current stop
[[ stitchable ]] half4 strada(float2 position, half4 color, float2 size, float time, float progresso, float respiro, half4 colore) {
    float2 uv = position / size;               // x along the road, y across
    float x = uv.x, y = abs(uv.y - 0.5) * 2.0; // 0 at the centre line
    float fatto = step(x, progresso);
    // done: a soft teal tube with lights that travel slowly toward the end of the done part
    float tubo = 1.0 - smoothstep(0.35, 1.0, y);
    float luci = 0.0;
    for (int i = 0; i < 3; i++) {
        float fase = fract(time * 0.06 + float(i) / 3.0);
        float px = fase * progresso;
        luci += exp(-pow((x - px) * size.x / 14.0, 2.0)) * (1.0 - fase);
    }
    float3 teal = float3(colore.rgb), chiaro = float3(1.0, 0.97, 0.92);
    float3 c1 = teal + chiaro * luci * 0.8 + 0.06 * respiro;
    float a1 = tubo * (0.92 + 0.08 * respiro) + luci * (1.0 - y) * 0.6;
    // still to do: quiet dots
    float puntini = step(0.5, fract(x * size.x / 14.0)) * (1.0 - smoothstep(0.15, 0.45, y));
    float3 c2 = float3(colore.rgb);
    float a2 = puntini * 0.40;
    float a = mix(a2, a1, fatto);
    float3 c = mix(c2, c1, fatto);
    return half4(half3(c * a), half(a));       // premultiplied
}

// ─────────────────────────────── 3. Tappa, alive: drawn with distance functions
// umore: 0 calm, 1 happy (smiling eyes). guarda: where the eyes drift (-1…1).
[[ stitchable ]] half4 tappaViva(float2 position, half4 color, float2 size, float time, float respiro, float umore, float movimento) {
    float s = min(size.x, size.y);
    float2 p = (position - size * 0.5) / (s * 0.5);   // -1…1, y down
    p.y = -p.y;                                        // y up
    float aa = 2.2 / s;
    float t = time * movimento;
    // breathing: a soft squash and a slow float
    float galleggia = 0.035 * sin(t * 0.55);
    float2 q = p - float2(0.0, galleggia - 0.05);
    q.y /= 1.0 + 0.035 * respiro;
    q.x /= 1.0 - 0.015 * respiro;

    float4 out = float4(0.0);
    // halo behind, breathing
    float bordo = 1.0 - smoothstep(0.55, 0.98, max(abs(p.x), abs(p.y)));    // fades to nothing before the frame's edge
    float alone = exp(-pow(length(p - float2(0.0, -0.05)), 2.0) * (3.2 - 0.9 * respiro)) * (0.14 + 0.20 * respiro) * bordo;
    out = over(out, float3(0.75, 1.0, 0.92), alone * 0.9);
    // wheels
    float ruote = min(length(q - float2(-0.36, -0.55)) - 0.13, length(q - float2(0.36, -0.55)) - 0.13);
    out = over(out, float3(0.17, 0.19, 0.24), fill(ruote, aa));
    // pantograph
    float panto = min(min(sdSegment(q, float2(0.0, 0.48), float2(0.12, 0.62)), sdSegment(q, float2(0.12, 0.62), float2(-0.04, 0.74))),
                      sdSegment(q, float2(-0.26, 0.80), float2(0.26, 0.80))) - 0.028;
    out = over(out, float3(0.17, 0.19, 0.24), fill(panto, aa));
    // body with a gentle top light
    float corpo = sdRoundBox(q, float2(0.66, 0.50), 0.24);
    float3 alto = float3(0.11, 0.66, 0.54), basso = float3(0.04, 0.45, 0.38);
    float3 cc = mix(basso, alto, smoothstep(-0.5, 0.5, q.y));
    cc += 0.08 * (1.0 - smoothstep(0.0, 0.25, abs(corpo + 0.05))) * step(0.2, q.y);   // rim light on top
    out = over(out, cc, fill(corpo, aa));
    // bumper stripe
    out = over(out, float3(0.45, 0.80, 0.70), fill(sdRoundBox(q - float2(0.0, -0.33), float2(0.38, 0.03), 0.03), aa) * 0.9);
    // eyes: blink every ~5 s; drift slowly
    float fase = fract(t / 5.3 + 0.37);
    float palpebra = fase > 0.955 ? 1.0 - sin((fase - 0.955) / 0.045 * M_PI_F) : 1.0;
    float2 guarda = float2(0.045 * sin(t * 0.31), 0.025 * sin(t * 0.23 + 1.0));
    for (int i = -1; i <= 1; i += 2) {
        float2 c = float2(0.27 * float(i), 0.08);
        if (umore > 0.5) {
            // happy: an upside-down arc «^»
            float arco = abs(length(q - c - float2(0.0, -0.06)) - 0.12) - 0.032;
            arco = max(arco, -(q.y - c.y + 0.02));
            out = over(out, float3(0.13, 0.15, 0.19), fill(arco, aa));
        } else {
            float occhio = sdRoundBox(q - c, float2(0.16, 0.15 * max(palpebra, 0.08)), 0.08 * max(palpebra, 0.3));
            out = over(out, float3(1.0), fill(occhio, aa));
            float pupilla = length((q - c - guarda) / float2(1.0, max(palpebra, 0.08))) - 0.075;
            out = over(out, float3(0.13, 0.15, 0.19), fill(pupilla, aa) * fill(occhio, aa));
            out = over(out, float3(1.0), fill(length(q - c - guarda - float2(0.03, 0.035)) - 0.022, aa) * step(0.5, palpebra));
        }
    }
    // cheeks, a little warmer when breathing in
    float guance = min(length((q - float2(-0.45, -0.12)) / float2(1.0, 0.7)) - 0.075, length((q - float2(0.45, -0.12)) / float2(1.0, 0.7)) - 0.075);
    out = over(out, float3(0.98, 0.58, 0.60), fill(guance, aa) * (0.55 + 0.2 * respiro));
    // smile
    float sorriso = abs(length(q - float2(0.0, -0.02)) - 0.17) - 0.026;
    sorriso = max(sorriso, q.y + 0.10);
    out = over(out, float3(0.13, 0.15, 0.19), fill(sorriso, aa));
    return half4(half3(out.rgb * out.a), half(out.a));   // premultiplied
}

// ─────────────────────────────── 4. Occhi: two eyes shaped like the capsules patients take
// Each eye is a glossy two-tone capsule: the top half in the section's colour («colore»), the bottom half cream, a thin
// seam, cylinder shading, a gloss stripe, a soft outline and shadow. They blink (the capsule squashes) at irregular
// moments, drift, glow with the breath and look where the finger is. umore: 0 calm, 1 happy (they tilt inward like a
// smile), 2 thinking (they glance up and aside).
static float apertura(float t) {
    float seg = floor(t / 4.6);
    float r = hash21(float2(seg, 7.0));
    float quando = seg * 4.6 + 0.8 + r * 3.0;
    float dt = t - quando;
    float chiudi = smoothstep(0.0, 0.07, dt) * (1.0 - smoothstep(0.09, 0.2, dt));
    if (r > 0.72) { float d2 = dt - 0.32; chiudi = max(chiudi, smoothstep(0.0, 0.07, d2) * (1.0 - smoothstep(0.09, 0.2, d2))); }
    return 1.0 - 0.90 * chiudi;
}
[[ stitchable ]] half4 occhi(float2 position, half4 color, float2 size, float time, float respiro, float2 guarda, float movimento, float umore, half4 colore) {
    float2 p = (position - size * 0.5) / (size.y * 0.5);
    p.y = -p.y;
    float aa = 2.4 / size.y;
    float t = time * movimento;
    float aperto = movimento > 0.5 ? apertura(t) : 1.0;
    float2 deriva = float2(0.05 * sin(t * 0.27), 0.035 * sin(t * 0.19 + 2.0)) * movimento;
    float2 sposta = float2(guarda.x * 0.30, -guarda.y * 0.22) + deriva;
    if (umore > 1.5) { sposta += float2(0.14, 0.12) * (0.8 + 0.2 * sin(t * 0.4)); aperto = mix(1.0, aperto, 0.5); }
    float felice = (umore > 0.5 && umore < 1.5) ? 1.0 : 0.0;
    float3 sopra = float3(colore.rgb), sotto = float3(1.0, 0.97, 0.92), inchiostro = float3(0.06, 0.23, 0.27);
    float4 out = float4(0.0);
    for (int i = -1; i <= 1; i += 2) {
        float2 c = float2(0.62 * float(i), 0.0) + sposta;
        float2 q = p - c;
        // happy: the capsules lean inward like a smile and get a little shorter
        float ang = felice * 0.55 * float(i);
        float2 qr = float2(cos(ang) * q.x - sin(ang) * q.y, sin(ang) * q.x + cos(ang) * q.y);
        float alto = 0.46 * aperto * (1.0 - 0.18 * felice);
        float raggio = 0.20 * min(1.0, aperto * 2.2);
        float d = sdRoundBox(qr, float2(0.20, alto), raggio);
        // shadow and glow behind
        float ombra = exp(-max(sdRoundBox(qr - float2(0.03, -0.06), float2(0.20, alto), raggio), 0.0) * 12.0) * 0.20;
        out = over(out, inchiostro, ombra);
        out = over(out, float3(1.0), exp(-max(d, 0.0) * 7.0) * (0.18 + 0.22 * respiro));
        // the capsule: two halves, a seam, round shading, a gloss stripe
        float meta = smoothstep(-aa, aa, qr.y);
        float3 col = mix(sotto, sopra, meta);
        col = mix(col, sopra * 0.55, (1.0 - smoothstep(0.0, 0.02, abs(qr.y))) * 0.55 * step(0.25, aperto));
        float lato = clamp(qr.x / 0.20, -1.0, 1.0);
        col *= 0.80 + 0.20 * sqrt(max(1.0 - lato * lato, 0.0));
        float lucido = exp(-pow((qr.x + 0.08) / 0.035, 2.0)) * (1.0 - smoothstep(alto * 0.35, alto * 0.85, abs(qr.y - alto * 0.15))) * 0.65;
        col = mix(col, float3(1.0), lucido);
        out = over(out, col, fill(d, aa));
        out = over(out, inchiostro, (1.0 - smoothstep(0.0, 0.018, abs(d))) * 0.35);
    }
    return half4(half3(out.rgb * out.a), half(out.a));
}

// ─────────────────────────────── 5. Aureola: a comet of light that slowly circles the face
// No solid shapes: a soft glow for the face, a comet (white-gold head, a tail that fades through turquoise into light
// blue) turning once every ~16 s, and small sparkles it sheds as it goes, drifting outward, twinkling, fading.
// Light is accumulated, then turned into one soft colour and alpha (premultiplied).
[[ stitchable ]] half4 aureola(float2 position, half4 color, float2 size, float time, float respiro, float movimento) {
    float2 p = (position - size * 0.5) / (min(size.x, size.y) * 0.5);
    float r = length(p);
    float a = atan2(p.y, p.x);
    float t = time * movimento + 2.0;
    const float due_pi = 6.2831853;
    float omega = due_pi / 16.0;
    float theta = omega * t;
    float R = 0.62 + 0.02 * respiro;
    float3 bianco = float3(1.0), oro = float3(1.0, 0.80, 0.42), turchese = float3(0.22, 0.80, 0.78), azzurro = float3(0.42, 0.70, 0.98);
    float3 luce = float3(0.0);
    float peso = 0.0;

    // the face: a soft inner glow, no outline
    float viso = (1.0 - smoothstep(R - 0.30, R + 0.02, r)) * (0.22 + 0.10 * respiro);
    luce += mix(bianco, turchese, 0.15) * viso; peso += viso;

    // the comet's tail: behind the head along the circle, fading and widening
    float delta = fmod(theta - a + due_pi * 8.0, due_pi);
    if (delta < 3.6) {
        float largo = 0.016 + 0.035 * min(delta, 2.0);
        float coda = exp(-delta * 1.5) * exp(-pow((r - R) / largo, 2.0)) * (0.85 + 0.15 * respiro);
        float3 c = mix(mix(bianco, oro, smoothstep(0.0, 0.35, delta)), mix(turchese, azzurro, smoothstep(1.0, 2.6, delta)), smoothstep(0.3, 1.3, delta));
        luce += c * coda; peso += coda;
    }
    // the head: a bright point with a turquoise halo
    float2 testa = R * float2(cos(theta), sin(theta));
    float d2 = dot(p - testa, p - testa);
    float nucleo = exp(-d2 / 0.0018) * (1.1 + 0.3 * respiro);
    float alone = exp(-d2 / 0.020) * 0.45;
    luce += mix(bianco, oro, 0.25) * nucleo + turchese * alone; peso += nucleo + alone;

    // the sparkles it sheds: born just behind the head, drifting outward and back, twinkling, fading
    for (int k = 0; k < 30; k++) {
        float fk = float(k);
        float h = hash21(float2(fk, 11.0));
        float vita = 2.4 + 1.8 * h;
        float l = fract(t / vita + h);
        float nascita = t - l * vita;
        float ang = omega * nascita - 0.12 - 0.30 * h - l * (0.20 + 0.15 * h);
        float dist = R + 0.01 + l * (0.14 + 0.16 * h) * (h > 0.85 ? -0.6 : 1.0);
        float2 d = p - dist * float2(cos(ang), sin(ang));
        float sz = 0.016 * (1.0 - 0.5 * l) * (0.7 + 0.6 * h);
        float nuc = exp(-dot(d, d) / (sz * sz));
        float croce = 0.5 * (exp(-abs(d.x) / (sz * 0.30)) * exp(-abs(d.y) / (sz * 3.2)) + exp(-abs(d.y) / (sz * 0.30)) * exp(-abs(d.x) / (sz * 3.2)));
        float brilla = 0.7 + 0.3 * sin(t * 2.6 + fk * 1.7);
        float I = (nuc + croce * 0.55) * pow(1.0 - l, 1.7) * brilla;
        float3 c = h < 0.34 ? oro : (h < 0.67 ? turchese : bianco);
        luce += c * I; peso += I;
    }

    float A = clamp(peso, 0.0, 1.0) * (1.0 - smoothstep(0.94, 1.0, r));
    float3 rgb = luce / max(peso, 1e-4);
    return half4(half3(rgb * A), half(A));
}
