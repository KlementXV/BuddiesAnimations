import SwiftUI

/// A SwiftUI mascot with body states, expressions, and one-shot body and eye gestures.
public struct BotView: View {
    private let style: BotStyle
    private let appearance: PoseAppearance
    private let gaze: BotGaze?
    private let intensity: Double
    private let isAnimated: Bool
    private let eyeAction: BotEyeAction?
    private let bodyAction: BotBodyAction?
    private let idleMotion: Double
    private let blinkSpeed: Double
    private let isFrozen: Bool
    private let animationPreview: BotAnimationPreview?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var playback: Playback

    /// - Parameters:
    ///   - style: The Buddy’s seed, hue and optional accessory.
    ///   - state: The movement and default expression that the mascot should display.
    ///     Use `.loading` to transform the mascot into a three-dot indicator.
    ///   - gaze: A target in normalized view coordinates. Use `nil` for the state's ambient gaze.
    ///   - intensity: Speech movement strength, from 0 to 1.
    ///   - isAnimated: Set to false to display still poses, such as in a style picker.
    ///   - expression: An optional override for the state’s automatic eye expression.
    ///   - eyeAction: A one-shot animation. Supply a new action to replay it, or nil to clear it.
    ///   - bodyAction: A one-shot body gesture. Supply a new action to replay it, or nil to stop it.
    ///   - idleMotion: Ambient body and gaze movement in `.idle` and `.resting`, from 0 to 1.
    ///   - blinkSpeed: Automatic blink speed, from 0 (off) to 2 (twice normal speed).
    ///   - isFrozen: Pause the pose and stop driving animation frames. Style changes remain visible.
    ///   - animationPreview: Sample the actions over a still state pose at the supplied time.
    ///     Frozen and reduced-motion presentations take precedence over gesture playback.
    public init(
        style: BotStyle = .atlas,
        state: BotState = .idle,
        gaze: BotGaze? = nil,
        intensity: Double = 0.65,
        isAnimated: Bool = true,
        expression: BotExpression = .automatic,
        eyeAction: BotEyeAction? = nil,
        bodyAction: BotBodyAction? = nil,
        idleMotion: Double = 0.5,
        blinkSpeed: Double = 1,
        isFrozen: Bool = false,
        animationPreview: BotAnimationPreview? = nil
    ) {
        let appearance = PoseAppearance(state: state, expression: expression)
        self.style = style
        self.appearance = appearance
        _playback = State(initialValue: Playback(
            displayedAppearance: appearance, displayedGaze: gaze, blinkClock: BotBlinkClock(speed: blinkSpeed)
        ))
        self.gaze = gaze
        self.intensity = intensity
        self.isAnimated = isAnimated
        self.eyeAction = eyeAction
        self.bodyAction = bodyAction
        self.idleMotion = idleMotion
        self.blinkSpeed = BotMotion.normalizedBlinkSpeed(blinkSpeed)
        self.isFrozen = isFrozen
        self.animationPreview = animationPreview
    }

    public var body: some View {
        let inputs = PlaybackInputs(
            appearance: appearance, gaze: gaze, blinkSpeed: blinkSpeed,
            eye: eyeAction?.id, body: bodyAction?.id,
            frozen: isFrozen, previewing: animationPreview != nil, animated: motionEnabled
        )
        content
            .aspectRatio(1, contentMode: .fit)
            .onChange(of: inputs, initial: true, updatePlayback)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Buddy"))
            .accessibilityValue(Text(accessibilityDescription(for: playback.frozen?.appearance ?? appearance)))
    }

    private var motionEnabled: Bool { isAnimated && !reduceMotion }

    private func updatePlayback(_ old: PlaybackInputs, _ new: PlaybackInputs) {
        let initial = old == new
        if initial || old.frozen != new.frozen {
            if isFrozen { freeze(initially: initial) } else { thaw() }
        }
        let now = animationDate(at: Date())
        if old.blinkSpeed != new.blinkSpeed {
            playback.blinkClock.setSpeed(blinkSpeed, at: now.timeIntervalSince(playback.startDate))
        }
        if !motionEnabled {
            playback.poseTransition = nil
            playback.gazeTransition = nil
        }
        if !motionEnabled || new.previewing {
            playback.eyePlayback = nil
            playback.bodyPlayback = nil
        }
        guard !isFrozen else { return }
        if appearance != playback.displayedAppearance {
            updateAppearance(to: appearance, at: now)
        }
        if gaze != playback.displayedGaze {
            let direction = currentGaze(at: now)
            playback.displayedGaze = gaze
            if motionEnabled {
                playback.gazeTransition = GazeTransition(from: direction, start: now)
                liven()
            }
        }
        guard motionEnabled, !new.previewing, appearance.state != .loading else { return }
        if (initial && new.eye != nil) || old.eye != new.eye { updateEyeAction(at: now) }
        if (initial && new.body != nil) || old.body != new.body { updateBodyAction(at: now) }
    }

    private var frameInterval: TimeInterval {
        let atRest = [.idle, .resting, .offline].contains(playback.displayedAppearance.state)
        return atRest && playback.activeUntil == nil ? 1.0 / 30 : 1.0 / 60
    }

    /// Keep a single timer while a pointer sends continuous gaze changes.
    private func liven() {
        let running = playback.activeUntil != nil
        playback.activeUntil = .now.advanced(by: .seconds(2.5))
        guard !running else { return }
        Task { @MainActor in
            while let deadline = playback.activeUntil {
                do { try await Task.sleep(until: deadline, clock: .continuous) }
                catch { break }
                if playback.activeUntil == deadline { break }
            }
            playback.activeUntil = nil
        }
    }

    @ViewBuilder private var content: some View {
        if let frozen = playback.frozen {
            canvas(for: frozen.frame)
        } else if let animationPreview {
            canvas(for: previewPresentation(at: animationPreview.elapsed))
        } else {
            TimelineView(.animation(minimumInterval: frameInterval, paused: !motionEnabled || isFrozen)) { timeline in
                canvas(for: presentation(at: animationDate(at: timeline.date)))
            }
        }
    }

    private func accessibilityDescription(for appearance: PoseAppearance) -> String {
        let state = appearance.state.rawValue.capitalized
        guard appearance.state != .loading, appearance.expression != .automatic else { return state }
        return "\(state), \(appearance.expression.rawValue.capitalized)"
    }

    private func animationDate(at date: Date) -> Date {
        (playback.frozen?.date ?? date).addingTimeInterval(-playback.pausedDuration)
    }

    private func presentation(at date: Date) -> BotPresentation {
        let pose = animatedPose(at: date)
        return BotPresentation(
            pose: pose,
            gaze: currentGaze(at: date),
            loading: loadingFrame(at: date, for: pose),
            state: motionEnabled ? playback.displayedAppearance.state : appearance.state
        )
    }

    private func previewPresentation(at elapsed: TimeInterval) -> BotPresentation {
        let still = BotMotion.pose(
            for: appearance.state,
            elapsed: 0,
            phase: 0,
            intensity: intensity,
            reduceMotion: true,
            expression: appearance.expression,
            traits: style.traits
        )
        let showsGestures = motionEnabled && appearance.state != .loading
        let body = BotBodyMotion.pose(for: showsGestures ? bodyAction?.animation : nil, elapsed: elapsed)
        var pose = body.applying(to: still)
        if showsGestures, let animation = eyeAction?.animation {
            pose = BotMotion.apply(animation, to: pose, elapsed: elapsed)
        }
        let loading = appearance.state == .loading
            ? BotLoadingMotion.frame(progress: 1, elapsed: 0, reduceMotion: true)
            : nil
        return BotPresentation(
            pose: pose, gaze: BotGazeAim(gaze), loading: loading,
            state: appearance.state
        )
    }

    private func freeze(initially: Bool) {
        let now = Date()
        let still = initially || animationPreview != nil
        let frame = still
            ? previewPresentation(at: animationPreview?.elapsed ?? 0)
            : presentation(at: animationDate(at: now))
        playback.frozen = FrozenPresentation(frame: frame, appearance: still ? appearance : playback.displayedAppearance, date: now)
    }

    private func thaw() {
        guard let frozen = playback.frozen else { return }
        let now = Date()
        playback.pausedDuration += max(0, now.timeIntervalSince(frozen.date))
        playback.frozen = nil

        let date = animationDate(at: now)
        playback.eyePlayback = nil
        playback.bodyPlayback = nil
        updateAppearance(to: appearance, at: date, from: frozen.frame)
        playback.displayedGaze = gaze
        playback.gazeTransition = motionEnabled ? GazeTransition(from: frozen.frame.gaze, start: date) : nil
    }

    private func updateAppearance(to target: PoseAppearance, at now: Date, from snapshot: BotPresentation? = nil) {
        defer { playback.displayedAppearance = target }

        let changingState = playback.displayedAppearance.state != target.state
        guard motionEnabled else {
            if changingState { playback.stateEnteredAt = now }
            return
        }
        guard snapshot != nil || playback.displayedAppearance.state != .loading || target.state != .loading else { return }

        let enteringLoading = target.state == .loading
        var source = snapshot?.pose ?? (enteringLoading
            ? animatedPose(at: now)
            : pose(at: now, for: playback.displayedAppearance))
        // Start from the visible orientation without unwinding completed revolutions.
        source.yaw = source.yaw.remainder(dividingBy: 360)
        let targetLoadingProgress = enteringLoading ? 1.0 : 0.0
        let distance = abs(targetLoadingProgress - source.loadingProgress)
        let duration: TimeInterval
        let loading: LoadingTransition?

        if !enteringLoading, playback.displayedAppearance.state == .loading, source.loadingProgress == 1,
           let frame = snapshot?.loading ?? loadingFrame(at: now, for: source) {
            duration = BotLoadingMotion.returnDuration
            loading = .reassemble(from: frame)
        } else {
            let poseDuration = changingState && target.state == .surprised ? 0.18 : 0.32
            duration = max(poseDuration, distance * BotLoadingMotion.transitionDuration)
            if let snapshot {
                loading = snapshot.loading.map { .blend(from: $0) }
            } else if let active = playback.poseTransition, active.loading != nil, active.progress(at: now) < 1,
               let frame = loadingFrame(at: now, for: source) {
                loading = .blend(from: frame)
            } else {
                loading = nil
            }
        }

        if changingState {
            // When returning from the dots, let the face become visible before its reaction.
            let delay = target.state == .surprised ? duration * source.loadingProgress * 0.78 : 0
            playback.stateEnteredAt = now.addingTimeInterval(delay)
        }
        liven()
        playback.poseTransition = PoseTransition(
            from: source,
            start: now,
            duration: duration,
            loading: loading
        )

        if enteringLoading {
            playback.eyePlayback = nil
            playback.bodyPlayback = nil
        }
    }

    private func updateBodyAction(at now: Date) {
        let animation = bodyAction?.animation
        var source = bodyPose(at: now)
        source.yaw = source.yaw.remainder(dividingBy: 360)
        source.pitch = source.pitch.remainder(dividingBy: 360)
        playback.bodyPlayback = animation == nil && source == BotBodyPose()
            ? nil
            : BodyPlayback(animation: animation, from: source, start: now)
        if playback.bodyPlayback != nil { liven() }
    }

    private func updateEyeAction(at now: Date) {
        let animation = eyeAction?.animation
        let source = eyeGesture(at: now)
        playback.eyePlayback = animation == nil && source == BotPose()
            ? nil
            : EyePlayback(animation: animation, from: source, start: now)
        if playback.eyePlayback != nil { liven() }
    }

    private func eyeGesture(at date: Date) -> BotPose {
        guard motionEnabled, let eyePlayback = playback.eyePlayback else { return BotPose() }
        return BotMotion.eyeGesture(
            for: eyePlayback.animation,
            elapsed: date.timeIntervalSince(eyePlayback.start),
            from: eyePlayback.from
        )
    }

    private func bodyPose(at date: Date) -> BotBodyPose {
        guard motionEnabled, let bodyPlayback = playback.bodyPlayback else { return BotBodyPose() }
        return BotBodyMotion.pose(
            for: bodyPlayback.animation,
            elapsed: date.timeIntervalSince(bodyPlayback.start),
            from: bodyPlayback.from
        )
    }

    private func animatedPose(at date: Date) -> BotPose {
        let base = pose(at: date, for: motionEnabled ? playback.displayedAppearance : appearance)
        let pose = bodyPose(at: date).applying(to: base)
        guard playback.eyePlayback != nil else { return pose }
        return BotMotion.applyingEyeGesture(eyeGesture(at: date), to: pose)
    }

    private func pose(at date: Date, for target: PoseAppearance) -> BotPose {
        let elapsed = date.timeIntervalSince(playback.startDate)
        let target = BotMotion.pose(
            for: target.state,
            elapsed: elapsed,
            phase: 0,
            intensity: intensity,
            reduceMotion: !motionEnabled,
            expression: target.expression,
            idleMotion: idleMotion,
            blinkSpeed: playback.blinkClock.speed,
            blinkElapsed: playback.blinkClock.elapsed(at: elapsed),
            traits: style.traits,
            stateElapsed: date.timeIntervalSince(playback.stateEnteredAt ?? playback.startDate)
        )

        guard motionEnabled, let poseTransition = playback.poseTransition else { return target }
        let progress = poseTransition.progress(at: date)
        guard progress < 1 else { return target }

        let eased = progress * progress * (3 - 2 * progress)
        var pose = poseTransition.from.interpolated(to: target, progress: eased)
        let contraction = target.loadingProgress - poseTransition.from.loadingProgress
        pose.offsetY += BotLoadingMotion.hopOffset(
            transitionProgress: progress,
            contraction: contraction
        )
        pose.yaw += BotLoadingMotion.yawAngle(
            transitionProgress: progress,
            contraction: contraction
        )
        return pose
    }

    private func currentGaze(at date: Date) -> BotGazeAim {
        let target = BotGazeAim(motionEnabled ? playback.displayedGaze : gaze)
        guard motionEnabled, let gazeTransition = playback.gazeTransition else { return target }
        let progress = min(1, max(0, date.timeIntervalSince(gazeTransition.start) / 0.18))
        let eased = 1 - pow(1 - progress, 3)
        return gazeTransition.from.interpolated(to: target, progress: eased)
    }

    private func loadingFrame(at date: Date, for pose: BotPose) -> BotLoadingFrame? {
        let ordinary = pose.loadingProgress > 0
            ? BotLoadingMotion.frame(
                progress: pose.loadingProgress,
                elapsed: date.timeIntervalSince(playback.startDate),
                reduceMotion: !motionEnabled,
                mascotOffsetY: pose.offsetY
            )
            : nil

        guard motionEnabled, let poseTransition = playback.poseTransition, let loading = poseTransition.loading else { return ordinary }
        let progress = poseTransition.progress(at: date)
        guard progress < 1 else { return ordinary }

        switch loading {
        case .reassemble(let source):
            return BotLoadingMotion.reassembly(progress: progress, from: source)
        case .blend(let source):
            let eased = progress * progress * (3 - 2 * progress)
            return source.interpolated(to: ordinary ?? BotLoadingMotion.mascotFrame, progress: eased)
        }
    }

    private func canvas(for frame: BotPresentation) -> some View {
        BuddyCanvas(
            style: style,
            state: frame.state,
            pose: frame.pose,
            gaze: frame.gaze,
            loading: frame.loading
        )
    }
}

/// Only properties that trigger a transition need an observer.
private struct PlaybackInputs: Equatable {
    let appearance: PoseAppearance
    let gaze: BotGaze?
    let blinkSpeed: Double
    let eye: UUID?
    let body: UUID?
    let frozen: Bool
    let previewing: Bool
    let animated: Bool
}

private struct Playback {
    let startDate = Date()
    var stateEnteredAt: Date?
    var displayedAppearance: PoseAppearance
    var displayedGaze: BotGaze?
    var blinkClock: BotBlinkClock
    var frozen: FrozenPresentation?
    var pausedDuration: TimeInterval = 0
    var poseTransition: PoseTransition?
    var gazeTransition: GazeTransition?
    var eyePlayback: EyePlayback?
    var bodyPlayback: BodyPlayback?
    var activeUntil: ContinuousClock.Instant?
}

private struct PoseAppearance: Equatable {
    let state: BotState
    let expression: BotExpression
}

private struct BotPresentation {
    let pose: BotPose
    let gaze: BotGazeAim
    let loading: BotLoadingFrame?
    let state: BotState
}

private struct FrozenPresentation {
    let frame: BotPresentation
    let appearance: PoseAppearance
    let date: Date
}

private struct PoseTransition {
    let from: BotPose
    let start: Date
    let duration: TimeInterval
    let loading: LoadingTransition?

    func progress(at date: Date) -> Double {
        min(1, max(0, date.timeIntervalSince(start) / duration))
    }
}

private enum LoadingTransition {
    case reassemble(from: BotLoadingFrame)
    case blend(from: BotLoadingFrame)
}

private struct GazeTransition {
    let from: BotGazeAim
    let start: Date
}

struct BotGazeAim {
    // Store the target weighted by its influence so releasing it can blend directly into ambient gaze.
    private var x: Double
    private var y: Double
    private var influence: Double

    init(_ target: BotGaze?) {
        x = target?.x ?? 0
        y = target?.y ?? 0
        influence = target == nil ? 0 : 1
    }

    func interpolated(to target: Self, progress: Double) -> Self {
        var aim = self
        aim.x += (target.x - x) * progress
        aim.y += (target.y - y) * progress
        aim.influence += (target.influence - influence) * progress
        return aim
    }

    func direction(in pose: BotPose) -> BotGaze {
        BotGaze(
            x: pose.gazeX * (1 - influence) + pose.eyeGestureGazeX * influence + x * pose.eyeGazeWeight,
            y: pose.gazeY * (1 - influence) + pose.eyeGestureGazeY * influence + y * pose.eyeGazeWeight
        )
    }
}

private struct EyePlayback {
    let animation: BotEyeAnimation?
    let from: BotPose
    let start: Date
}

private struct BodyPlayback {
    let animation: BotBodyAnimation?
    let from: BotBodyPose
    let start: Date
}
