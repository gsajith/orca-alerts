#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Thick glass with a rounded bevel: the flat middle magnifies what is behind it, the bevel
// refracts what lies just past the edge back in, splitting the colours, and a thin highlight
// runs along the rim.

// Distance from p (measured from the centre) to the edge of a rounded rectangle; negative inside.
static float roundedRectDistance(float2 p, float2 halfSize, float radius) {
    float2 q = abs(p) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

[[ stitchable ]] half4 liquidGlass(
    float2 position,
    SwiftUI::Layer backdrop,
    float2 size,
    float cornerRadius,
    float4 backdropBounds,
    float bevel,
    float minimumBevel,
    float refraction,
    float zoom,
    float dispersion,
    float4 tint
) {
    float2 halfSize = size / 2.0;
    float radius = min(cornerRadius, min(halfSize.x, halfSize.y));
    float2 p = position - halfSize;
    float d = roundedRectDistance(p, halfSize, radius);
    if (d > 0.5) return half4(0.0);

    float e = 0.5;
    float2 normal = normalize(float2(
        roundedRectDistance(p + float2(e, 0), halfSize, radius) - roundedRectDistance(p - float2(e, 0), halfSize, radius),
        roundedRectDistance(p + float2(0, e), halfSize, radius) - roundedRectDistance(p - float2(0, e), halfSize, radius)
    ) + 1e-6);

    // The bevel is a share of the half height with a floor, so short glass still gets a full rim;
    // refraction is in bevel widths.
    float halfHeight = min(halfSize.x, halfSize.y);
    float bevelWidth = min(max(bevel * halfHeight, minimumBevel), halfHeight);
    float depth = clamp(-d / bevelWidth, 0.0, 1.0);
    float2 bend = normal * refraction * bevelWidth * pow(1.0 - depth, 2.5);
    float2 magnified = halfSize + p / zoom;

    // Each wavelength bends by its own amount: taps spread across the spectrum, red bending least.
    float2 lo = backdropBounds.xy + 0.5;
    float2 hi = backdropBounds.xy + backdropBounds.zw - 0.5;
    float3 sum = float3(0.0);
    float3 weights = float3(0.0);
    for (int i = 0; i < 8; i++) {
        float t = float(i) / 7.0;
        float3 w = clamp(float3(1.5 - abs(4.0 * t - 1.0), 1.5 - abs(4.0 * t - 2.0), 1.5 - abs(4.0 * t - 3.0)), 0.0, 1.0);
        float2 at = clamp(magnified + bend * (1.0 + dispersion * (2.0 * t - 1.0)), lo, hi);
        sum += float3(backdrop.sample(at).rgb) * w;
        weights += w;
    }
    half3 glass = half3(sum / weights);
    glass = mix(glass, half3(tint.rgb), half(tint.a));

    float rim = smoothstep(1.6, 0.0, -d) * (0.25 + 0.55 * abs(dot(normal, normalize(float2(-1.0, -1.0)))));
    glass = mix(glass, half3(1.0), half(rim * 0.6));

    half coverage = half(smoothstep(0.5, -0.5, d));
    return half4(glass * coverage, coverage);
}
