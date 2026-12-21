import SwiftUI

/// A small robot head that idles on its Bubble. The idle motion follows Bloub's avatars
/// (github.com/meowsora/bloub): a wandering head, breathing, irregular blinks and occasional gestures.
struct CharacterView: View {
    // Doctronic brand colors.
    private static let canvas = Color(hex: 0xF9F9F4)
    private static let warm = Color(hex: 0xE5E2D9)
    private static let ink = Color(hex: 0x1A1A18)
    private static let accent = Color(hex: 0x2563EB)
    private static let cyan = Color(hex: 0x41C6EA)
    private static let blue400 = Color(hex: 0x60A5FA)

    /// Robots start at different points of their loops so a stack of Bubbles doesn't move in step.
    @State private var phase = Double.random(in: 0..<600)

    var body: some View {
        TimelineView(.animation) { context in
            let seconds = context.date.timeIntervalSinceReferenceDate + phase
            robot(Pose(at: seconds), seconds: seconds)
        }
        .frame(width: 39, height: 39)
    }

    private func robot(_ pose: Pose, seconds: Double) -> some View {
        GeometryReader { proxy in
            // Laid out in a 100-unit box.
            let s = proxy.size.width / 100
            ZStack {
                ZStack {
                    Capsule()
                        .fill(Self.ink.opacity(0.6))
                        .frame(width: 4 * s, height: 14 * s)
                        .position(x: 50 * s, y: 13 * s)
                    Circle()
                        .fill(RadialGradient(colors: [Self.blue400, Self.accent], center: .init(x: 0.35, y: 0.35), startRadius: 0, endRadius: 6 * s))
                        .frame(width: 10 * s, height: 10 * s)
                        .shadow(color: Self.blue400.opacity(pose.antennaGlow), radius: 4 * s)
                        .position(x: 50 * s, y: 7 * s)
                }
                .rotationEffect(.degrees(-pose.roll * 1.5), anchor: UnitPoint(x: 0.5, y: 0.22))
                ForEach([-1.0, 1.0], id: \.self) { side in
                    RoundedRectangle(cornerRadius: 3 * s)
                        .fill(LinearGradient(colors: [Self.blue400, Self.accent], startPoint: .top, endPoint: .bottom))
                        .frame(width: 9 * s, height: 22 * s)
                        .position(x: (50 + side * 41) * s, y: 56 * s)
                }
                RoundedRectangle(cornerRadius: 26 * s)
                    .fill(LinearGradient(colors: [.white, Self.canvas, Self.warm], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 78 * s, height: 70 * s)
                    .position(x: 50 * s, y: 57 * s)
                    .shadow(color: .black.opacity(0.25), radius: 1.5 * s, y: 1.5 * s)
                RoundedRectangle(cornerRadius: 17 * s)
                    .fill(LinearGradient(colors: [Self.ink.opacity(0.85), Self.ink], startPoint: .top, endPoint: .bottom))
                    .frame(width: 62 * s, height: 36 * s)
                    .position(x: 50 * s, y: 55 * s)
                ForEach([-1.0, 1.0], id: \.self) { side in
                    eye(pose, side: side, s: s)
                }
                .opacity(1 - pose.thinking)
                ForEach([-1.0, 0.0, 1.0], id: \.self) { slot in
                    thinkingDot(slot: slot, seconds: seconds, s: s)
                }
                .opacity(pose.thinking)
                Capsule()
                    .fill(.white.opacity(0.18))
                    .frame(width: 30 * s, height: 5 * s)
                    .position(x: 40 * s, y: 42 * s)
            }
            .scaleEffect(x: 1, y: pose.breath, anchor: .bottom)
            .rotationEffect(.degrees(pose.roll), anchor: UnitPoint(x: 0.5, y: 0.9))
            .offset(x: pose.driftX * s, y: pose.driftY * s)
        }
    }

    private func eye(_ pose: Pose, side: Double, s: CGFloat) -> some View {
        let openness: Double = side > 0 ? min(pose.lid, pose.wink) : pose.lid
        // The eye on the side the head turns toward foreshortens.
        let turn: Double = 1 - 0.02 * side * pose.yaw
        let winkStretch: Double = side > 0 ? 1 + (1 - pose.wink) * 0.5 : 1
        let width: Double = 9 * (1 + 0.25 * pose.wide) * turn * winkStretch
        let height: Double = 13 * (1 + 0.3 * pose.wide) * (0.06 + 0.94 * openness)
        let x: Double = 50 + side * 13.5 + pose.yaw * 0.8
        let y: Double = 55 + pose.pitch * 0.6 - pose.wide * 2
        return Capsule()
            .fill(Self.cyan)
            .frame(width: width * s, height: height * s)
            .shadow(color: Self.cyan.opacity(0.9), radius: 3 * s)
            .position(x: x * s, y: y * s)
    }

    private func thinkingDot(slot: Double, seconds: Double, s: CGFloat) -> some View {
        let pulse: Double = 0.5 + 0.5 * sin(2 * Double.pi * seconds / 0.9 - slot * 0.9)
        let x: Double = 50 + slot * 13
        let scale: Double = 0.7 + 0.5 * pulse
        let opacity: Double = 0.55 + 0.45 * pulse
        return Circle()
            .fill(Self.cyan)
            .frame(width: 7 * s, height: 7 * s)
            .scaleEffect(scale)
            .opacity(opacity)
            .shadow(color: Self.cyan.opacity(0.9), radius: 2.5 * s)
            .position(x: x * s, y: 55 * s)
    }
}

/// Where every moving part of the robot sits at one moment.
@MainActor
private struct Pose {
    /// Head turn in degrees, positive to the right and down.
    var yaw: Double
    var pitch: Double
    var roll: Double
    var driftX: Double
    var driftY: Double
    var breath: Double
    /// Eyelid openness from 0 (closed) to 1.
    var lid: Double
    var antennaGlow: Double
    var wide: Double
    var wink: Double
    var thinking: Double

    init(at seconds: Double) {
        let gesture = Self.gestures.value(time: seconds.truncatingRemainder(dividingBy: Self.gestures.duration))
        yaw = loopNoise(seconds, period: 11.3, seed: 0.4) * 5.5 + loopNoise(seconds, period: 3.7, seed: 2.1) * 1.6
        pitch = loopNoise(seconds, period: 9.1, seed: 1.3) * 4.2 + loopNoise(seconds, period: 4.3, seed: 0.7) * 1.3
        roll = loopNoise(seconds, period: 13.7, seed: 3.2) * 2.6 + gesture.roll
        driftX = loopNoise(seconds, period: 7.9, seed: 1.9) * 1.5
        driftY = loopNoise(seconds, period: 5.3, seed: 0.3) * 1.5
        breath = 1 + 0.015 * sin(2 * .pi * seconds / 3.4)
        lid = gesture.thinking > 0 ? 1 : Self.lid(at: seconds)
        antennaGlow = 0.5 + 0.5 * sin(2 * .pi * seconds / 1.6)
        wide = gesture.wide
        wink = gesture.wink
        thinking = gesture.thinking
    }

    private struct Gesture {
        var wide = 0.0
        var wink = 1.0
        var roll = 0.0
        var thinking = 0.0
    }

    /// A 16 second loop: wide eyes, a wink with a head tilt, then a moment of thinking dots.
    private static let gestures = KeyframeTimeline(initialValue: Gesture()) {
        KeyframeTrack(\.wide) {
            CubicKeyframe(0, duration: 4.5)
            SpringKeyframe(1, duration: 0.35)
            CubicKeyframe(1, duration: 0.9)
            SpringKeyframe(0, duration: 0.5)
            CubicKeyframe(0, duration: 9.75)
        }
        KeyframeTrack(\.wink) {
            CubicKeyframe(1, duration: 9)
            CubicKeyframe(0, duration: 0.1)
            CubicKeyframe(0, duration: 0.45)
            CubicKeyframe(1, duration: 0.15)
            CubicKeyframe(1, duration: 6.3)
        }
        KeyframeTrack(\.roll) {
            CubicKeyframe(0, duration: 8.9)
            SpringKeyframe(8, duration: 0.4)
            CubicKeyframe(8, duration: 0.4)
            SpringKeyframe(0, duration: 0.5)
            CubicKeyframe(0, duration: 5.8)
        }
        KeyframeTrack(\.thinking) {
            CubicKeyframe(0, duration: 12)
            CubicKeyframe(1, duration: 0.3)
            CubicKeyframe(1, duration: 2.2)
            CubicKeyframe(0, duration: 0.3)
            CubicKeyframe(0, duration: 1.2)
        }
    }

    /// Blink start times, 1.9 to 4.6 seconds apart, with a quick second blink after about one in five.
    private static let blinks: [Double] = {
        var state: UInt64 = 0x5eed
        func random() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double(state >> 11) / Double(UInt64(1) << 53)
        }
        var times: [Double] = []
        var t = 1.4
        while t < 120 {
            times.append(t)
            t += 1.9 + random() * 2.7
            if random() < 0.18 {
                times.append(t)
                t += 0.24
            }
        }
        return times
    }()

    private static let blinkPeriod = blinks.last! + 1.9
    private static let blinkDuration = 0.18

    private static func lid(at seconds: Double) -> Double {
        let time = seconds.truncatingRemainder(dividingBy: blinkPeriod)
        guard let start = blinks.last(where: { $0 <= time }) else { return 1 }
        let progress = (time - start) / blinkDuration
        if progress >= 1 { return 1 }
        // The lid shuts faster than it opens.
        return progress < 0.45 ? 1 - progress / 0.45 : (progress - 0.45) / 0.55
    }
}

/// A smooth wave that repeats every `period` seconds, from three stacked sines.
private func loopNoise(_ seconds: Double, period: Double, seed: Double) -> Double {
    let angle = seconds / period * 2 * .pi
    return 0.55 * sin(angle + seed) + 0.3 * sin(2 * angle + seed * 1.7 + 1.1) + 0.15 * sin(3 * angle + seed * 2.3 + 2.4)
}

private extension Color {
    init(hex: Int) {
        self.init(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}
