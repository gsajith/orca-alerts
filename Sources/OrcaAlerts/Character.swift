import SwiftUI

struct CharacterView: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.55, green: 0.78, blue: 1.0), Color(red: 0.25, green: 0.5, blue: 0.95)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            HStack(spacing: 7) {
                eye
                eye
            }
            .offset(y: -2)
            .keyframeAnimator(initialValue: 1.0, repeating: true) { eyes, openness in
                eyes.scaleEffect(x: 1, y: openness)
            } keyframes: { _ in
                CubicKeyframe(1.0, duration: 3.2)
                CubicKeyframe(0.1, duration: 0.08)
                CubicKeyframe(1.0, duration: 0.12)
            }
        }
        .frame(width: 30, height: 30)
    }

    private var eye: some View {
        Capsule()
            .fill(.white)
            .frame(width: 5, height: 8)
    }
}
