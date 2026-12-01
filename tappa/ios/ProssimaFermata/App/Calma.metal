#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// «Calma»: a slow aurora in Tappa's teal and a soft lavender, with a light that grows as you breathe in
// and fades as you breathe out. Movement is deliberately slow (one full drift takes about a minute).
[[ stitchable ]] half4 calma(float2 position, half4 color, float2 size, float time, float respiro) {
    float2 uv = position / size;
    float t = time * 0.05;
    float w1 = sin(uv.x * 3.0 + t * 2.0 + sin(uv.y * 2.0 + t) * 1.5);
    float w2 = sin(uv.y * 4.0 - t * 1.6 + cos(uv.x * 2.5 - t * 0.7) * 1.2);
    float w3 = sin((uv.x + uv.y) * 2.5 + t * 1.2);
    float m = (w1 + w2 + w3) / 6.0 + 0.5;

    half3 profondo = half3(0.04, 0.20, 0.24);
    half3 tappa    = half3(0.05, 0.42, 0.37);
    half3 lavanda  = half3(0.55, 0.58, 0.82);
    half3 col = mix(profondo, tappa, half(smoothstep(0.15, 0.85, m)));
    col = mix(col, lavanda, half(smoothstep(0.62, 1.0, m) * 0.40));

    // The breathing light, a little below the centre where the mascot stands.
    float d = distance(uv, float2(0.5, 0.58));
    float luce = exp(-d * d * (7.0 - 3.5 * respiro)) * (0.10 + 0.20 * respiro);
    col += half3(half(luce * 0.9), half(luce), half(luce * 0.95));

    col *= half(1.0 - 0.38 * pow(distance(uv, float2(0.5)), 2.0));
    return half4(col, 1.0);
}
