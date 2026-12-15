import SwiftUI

/// Liquid glass behind a Bubble, after github.com/bilalgursen/liquid-glass's card:
/// the screen behind it bends at the rim, frosts and takes a tint (Glass.metal).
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
    private var tint: (white: Double, cover: Double) { isDark ? (40.0 / 255, 0.62) : (1, 0.85) }

    func body(content: Content) -> some View {
        content
            .background {
                GeometryReader { proxy in
                    glass(frame: proxy.frame(in: .global))
                }
                .shadow(color: .black.opacity(0.08), radius: 9, y: 8)
                .shadow(color: .black.opacity(0.08), radius: 14, y: 13)
            }
            .overlay {
                if isDark {
                    shape.strokeBorder(.white.opacity(0.45), lineWidth: 0.95)
                    shape.strokeBorder(.black.opacity(0.17), lineWidth: 0.1)
                }
            }
    }

    @ViewBuilder
    private func glass(frame: CGRect) -> some View {
        if let backdropFrame = backdrop.frame {
            Image(decorative: backdropFrame.image, scale: backdropFrame.scale)
                .offset(x: -frame.minX, y: -frame.minY)
                .frame(width: frame.width, height: frame.height, alignment: .topLeading)
                .layerEffect(
                    Self.shaders.liquidGlass(
                        .float2(frame.size),
                        .float(cornerRadius),
                        .float2(backdrop.screenSize.width * 0.065, backdrop.screenSize.height * 0.065),
                        .float(3),
                        .float(1.5),
                        .float4(tint.white, tint.white, tint.white, tint.cover)
                    ),
                    maxSampleOffset: .zero
                )
        } else {
            shape
                .fill(Color(white: tint.white, opacity: tint.cover))
                .background(.ultraThinMaterial, in: shape)
        }
    }
}

extension View {
    func liquidGlass(_ backdrop: Backdrop, cornerRadius: CGFloat) -> some View {
        modifier(LiquidGlass(backdrop: backdrop, cornerRadius: cornerRadius))
    }
}
