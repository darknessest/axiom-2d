#if os(iOS)
import AVFoundation
import CoreHaptics
import UIKit

@MainActor
final class Feedback {
    static let shared = Feedback()
    private init() {}

    private var voices: [Cue: [AVAudioPlayer]] = [:]
    private var engine: CHHapticEngine?
    private var ready = false
    private var active: [(player: CHHapticPatternPlayer, end: TimeInterval)] = []
    private var generation = 0

    func prepare() {
        // Soundtrack owns the ambient session. Never override silent mode
        // or activate audio on a muted launch solely to warm up effects.
        if AVAudioSession.sharedInstance().category == .ambient {
            for cue in Cue.allCases where voices[cue] == nil {
                guard let url = Bundle.main.url(forResource: cue.rawValue, withExtension: "m4a") else { continue }
                let count = cue == .step ? 4 : 2
                var pool: [AVAudioPlayer] = []
                for _ in 0..<count {
                    guard let voice = try? AVAudioPlayer(contentsOf: url) else { continue }
                    voice.prepareToPlay()
                    pool.append(voice)
                }
                voices[cue] = pool
            }
        }
        guard !ready, CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            if engine == nil {
                let driver = try CHHapticEngine()
                driver.playsHapticsOnly = true
                driver.isAutoShutdownEnabled = true
                driver.stoppedHandler = { [weak self] _ in
                    Task { @MainActor in self?.invalidateEngine() }
                }
                driver.resetHandler = { [weak self] in
                    Task { @MainActor in self?.invalidateEngine() }
                }
                engine = driver
            }
            try engine?.start()
            ready = true
        } catch {
            invalidateEngine()
        }
    }

    private func invalidateEngine() {
        ready = false
        active.removeAll()
    }

    func cancel() {
        generation &+= 1
        for pool in voices.values {
            for voice in pool where voice.isPlaying {
                voice.pause()
                voice.currentTime = 0
            }
        }
        for item in active { try? item.player.stop(atTime: CHHapticTimeImmediate) }
        active.removeAll()
    }

    // One callback starts both channels. A reset invalidates even the
    // delayed footfalls of routes that were already scheduled.
    func play(_ cue: Cue, after: Double, strength: Double, sound: Bool, touch: Bool) {
        guard sound || touch, strength > 0 else { return }
        let ticket = generation
        let amplitude = Float(min(strength, 1))
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, after)) { [weak self] in
            guard let self, self.generation == ticket else { return }
            if (sound && self.voices[cue] == nil) || (touch && !self.ready) { self.prepare() }
            if sound { self.strike(cue, amplitude) }
            if touch { self.pulse(cue, amplitude) }
        }
    }

    private func strike(_ cue: Cue, _ amplitude: Float) {
        guard var pool = voices[cue], !pool.isEmpty else { return }
        // Reuse the oldest voice only if the entire pool is still busy.
        let voice = pool.remove(at: pool.firstIndex(where: { !$0.isPlaying }) ?? 0)
        pool.append(voice)
        voices[cue] = pool
        let trim: Float
        switch cue {
        case .step: trim = 0.43
        case .drag: trim = 0.48
        case .crush: trim = 0.85
        case .drop: trim = 0.72
        case .clamp: trim = 0.66
        case .shield: trim = 0.55
        }
        voice.volume = trim * amplitude
        voice.currentTime = 0
        voice.play()
    }

    private func pulse(_ cue: Cue, _ amplitude: Float) {
        if let engine, ready {
            do {
                let now = engine.currentTime
                active.removeAll { $0.end <= now }
                let pattern = try pattern(for: cue, amplitude: amplitude)
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: CHHapticTimeImmediate)
                active.append((player, now + pattern.duration + 0.05))
                return
            } catch {
                invalidateEngine()
            }
        }
        // This is a no-op on hardware without an impact actuator.
        let style: UIImpactFeedbackGenerator.FeedbackStyle
        switch cue {
        case .step: style = .light
        case .drag, .drop: style = .soft
        case .crush, .clamp: style = .heavy
        case .shield: style = .rigid
        }
        UIImpactFeedbackGenerator(style: style).impactOccurred(intensity: CGFloat(amplitude))
    }

    private func pattern(for cue: Cue, amplitude: Float) throws -> CHHapticPattern {
        var events: [CHHapticEvent] = []
        func hit(_ time: Double, _ force: Float, _ sharpness: Float, _ length: Double = 0) {
            let parameters = [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: amplitude * force),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ]
            if length > 0 {
                events.append(CHHapticEvent(eventType: .hapticContinuous, parameters: parameters,
                                            relativeTime: time, duration: length))
            } else {
                events.append(CHHapticEvent(eventType: .hapticTransient, parameters: parameters,
                                            relativeTime: time))
            }
        }
        switch cue {
        case .step:
            hit(0, 0.65, 0.70)
            hit(0.034, 0.36, 0.12)
        case .drag:
            hit(0, 0.37, 0.13, 0.24)
            for t in [0.012, 0.057, 0.096, 0.163, 0.216] { hit(t, 0.34, 0.68) }
        case .crush:
            hit(0, 1, 0.94)
            hit(0.015, 0.77, 0.06, 0.11)
            hit(0.070, 0.70, 0.80)
            hit(0.138, 0.52, 0.65)
            hit(0.211, 0.29, 0.63)
            hit(0.295, 0.18, 0.74)
        case .drop:
            hit(0, 0.51, 0.66)
            hit(0.025, 0.41, 0.33, 0.10)
            hit(0.125, 0.28, 0.18, 0.14)
            hit(0.265, 0.15, 0.07, 0.16)
            hit(0.68, 0.34, 0.03)
        case .clamp:
            hit(0, 0.98, 0.16)
            hit(0.043, 0.76, 0.82)
            hit(0.062, 0.40, 0.07, 0.08)
        case .shield:
            hit(0, 0.79, 1)
            hit(0.019, 0.42, 0.82, 0.065)
            hit(0.105, 0.25, 0.38, 0.07)
        }
        return try CHHapticPattern(events: events, parameters: [])
    }
}
#endif
