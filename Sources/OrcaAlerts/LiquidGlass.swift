import SwiftUI

/// Liquid glass behind a Bubble, after vetrino.edoardolunardi.dev: the screen behind it shows through
/// magnified, and the bevelled rim refracts what lies just past the edge (Glass.metal).
struct LiquidGlass: ViewModifier {
    let backdrop: Backdrop
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    private static let shaders: ShaderLibrary = {
        let installed = Bundle.main.url(forResource: "Glass", withExtension: "metallib")
        return ShaderLibrary(url: installed ?? Bundle.module.url(forResource: "default", withExtension: "metallib")!)
    }()

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: cornerRadius) }
    private var isDark: Bool { colorScheme == .dark }
    private var lift: Double { isDark ? 0.05 : 0.1 }
    private static let bevel: CGFloat = 0.4
    private static let minimumBevel: CGFloat = 20
    private static let refraction: CGFloat = 2
    private static let dispersion: CGFloat = 0.5

    func body(content: Content) -> some View {
        content
            .background {
                GeometryReader { proxy in
                    glass(frame: proxy.frame(in: .global))
                }
                .shadow(color: .black.opacity(0.08), radius: 9, y: 8)
                .shadow(color: .black.opacity(0.08), radius: 14, y: 13)
            }
    }

    private func maxBend(_ size: CGSize) -> CGSize {
        let halfHeight = min(size.width, size.height) / 2
        let bevelWidth = min(max(Self.bevel * halfHeight, Self.minimumBevel), halfHeight)
        let bend = Self.refraction * bevelWidth * (1 + Self.dispersion)
        return CGSize(width: bend, height: bend)
    }

    @ViewBuilder
    private func glass(frame: CGRect) -> some View {
        if let backdropFrame = backdrop.frame {
            Image(decorative: backdropFrame.image, scale: backdropFrame.scale)
                .offset(x: backdropFrame.origin.x - frame.minX, y: backdropFrame.origin.y - frame.minY)
                .frame(width: frame.width, height: frame.height, alignment: .topLeading)
                .layerEffect(
                    Self.shaders.liquidGlass(
                        .float2(frame.size),
                        .float(cornerRadius),
                        .float4(backdropFrame.origin.x - frame.minX, backdropFrame.origin.y - frame.minY, backdropFrame.size.width, backdropFrame.size.height),
                        .float(Self.bevel),
                        .float(Self.minimumBevel),
                        .float(Self.refraction),
                        .float(1.2),
                        .float(Self.dispersion),
                        .float4(1, 1, 1, lift)
                    ),
                    maxSampleOffset: maxBend(frame.size)
                )
        } else {
            shape
                .fill(Color(white: isDark ? 0.16 : 1, opacity: 0.6))
                .background(.ultraThinMaterial, in: shape)
        }
    }
}

extension View {
    func liquidGlass(_ backdrop: Backdrop, cornerRadius: CGFloat) -> some View {
        modifier(LiquidGlass(backdrop: backdrop, cornerRadius: cornerRadius))
    }
}
