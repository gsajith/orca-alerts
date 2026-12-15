#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// The card glass of github.com/bilalgursen/liquid-glass (MIT), ported from its engine.ts:
// the rim pulls the backdrop towards the centre, a frost blurs the bent picture,
// then the colours are saturated and covered by a tint.

// Distance from p (measured from the centre) to the edge of a rounded rectangle; negative inside.
static float roundedRectDistance(float2 p, float2 halfSize, float radius) {
    float2 q = abs(p) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

// Strongest at the rim, fading as (1 - |d| / (0.7 * half))^12, so the bend stays near the edge.
static float2 radialBend(float2 p, float d, float2 halfSize, float2 bend) {
    float ratio = clamp(1.0 - abs(d) / (min(halfSize.x, halfSize.y) * 0.7), 0.0, 1.0);
    float k = pow(ratio, 12.0) * smoothstep(1.5, -0.5, d);
    return -p / max(length(p), 1e-4) * k * bend;
}

[[ stitchable ]] half4 liquidGlass(
    float2 position,
    SwiftUI::Layer backdrop,
    float2 size,
    float cornerRadius,
    float2 bend,
    float frost,
    float saturation,
    float4 tint
) {
    float2 halfSize = size / 2.0;
    float radius = min(cornerRadius, min(halfSize.x, halfSize.y));
    float2 p = position - halfSize;
    float d = roundedRectDistance(p, halfSize, radius);
    if (d > 0.5) return half4(0.0);

    // Each frost tap is bent on its own, and taps outside the glass are left out, so the rim keeps its colour.
    half3 sum = half3(0.0);
    float total = 0.0;
    for (int i = 0; i < 32 && frost > 0.0; i++) {
        float f = float(i) + 0.5;
        float r = sqrt(f / 32.0) * 2.5 * frost;
        float a = f * 2.39996323;
        float2 t = p + r * float2(cos(a), sin(a));
        float dt = roundedRectDistance(t, halfSize, radius);
        float w = exp(-0.5 * r * r / (frost * frost)) * step(dt, 0.0);
        sum += backdrop.sample(halfSize + t + radialBend(t, dt, halfSize, bend)).rgb * half(w);
        total += w;
    }
    half3 glass = total > 1e-4
        ? sum / half(total)
        : backdrop.sample(position + radialBend(p, d, halfSize, bend)).rgb;

    half luma = dot(glass, half3(0.2126, 0.7152, 0.0722));
    glass = max(mix(half3(luma), glass, half(saturation)), half3(0.0));
    glass = mix(glass, half3(tint.rgb), half(tint.a));

    half coverage = half(smoothstep(0.5, -0.5, d));
    return half4(glass * coverage, coverage);
}
