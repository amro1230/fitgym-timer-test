import ActivityKit
import AVFoundation
import Foundation
import UIKit
import UserNotifications

enum RestSound: String, CaseIterable, Identifiable {
    case beeps = "Beeps"
    case whistle = "Whistle"
    case bell = "Boxing bell"
    case chime = "Chime"
    case voice = "Voice: \"Let's go!\""
    var id: String { rawValue }
    var file: String? {
        switch self {
        case .beeps: return "beeps"
        case .whistle: return "whistle"
        case .bell: return "bell"
        case .chime: return "chime"
        case .voice: return nil
        }
    }
}

/// The rest timer. It runs on the phone itself. While it counts, a silent sound
/// loops so iPhone keeps the app awake when locked; at the end it plays the chosen
/// sound as "playback" audio, which the silent switch does not mute.
final class RestTimer: ObservableObject {
    @Published var endDate: Date?
    @Published var log: [String] = UserDefaults.standard.stringArray(forKey: "log") ?? []
    @Published var sound: RestSound = RestSound(rawValue: UserDefaults.standard.string(forKey: "sound") ?? "") ?? .beeps {
        didSet { UserDefaults.standard.set(sound.rawValue, forKey: "sound") }
    }
    @Published var useIsland: Bool = UserDefaults.standard.object(forKey: "island") as? Bool ?? true {
        didSet { UserDefaults.standard.set(useIsland, forKey: "island") }
    }
    @Published var alsoNotify: Bool = UserDefaults.standard.bool(forKey: "notify") {
        didSet { UserDefaults.standard.set(alsoNotify, forKey: "notify") }
    }

    private var keepAlive: AVAudioPlayer?
    private var player: AVAudioPlayer?
    private let speech = AVSpeechSynthesizer()
    private var work: DispatchWorkItem?
    private var activity: Activity<RestAttributes>?
    private var planned: Date?

    func start(_ seconds: Int) {
        cancel(log: false)
        let end = Date().addingTimeInterval(TimeInterval(seconds))
        endDate = end
        planned = end
        setSession(duck: false)
        if let url = Bundle.main.url(forResource: "silence", withExtension: "wav") {
            keepAlive = try? AVAudioPlayer(contentsOf: url)
            keepAlive?.numberOfLoops = -1
            keepAlive?.play()
        }
        if useIsland { startActivity(end: end, total: seconds) }
        if alsoNotify { scheduleNotification(in: seconds) }
        let w = DispatchWorkItem { [weak self] in self?.finish() }
        work = w
        DispatchQueue.main.asyncAfter(wallDeadline: .now() + .seconds(seconds), execute: w)
        add("Started \(fmt(seconds))")
    }

    func cancel(log: Bool = true) {
        work?.cancel()
        work = nil
        let wasRunning = endDate != nil
        endDate = nil
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        activity = nil
        for a in Activity<RestAttributes>.activities {
            Task { await a.end(nil, dismissalPolicy: .immediate) }
        }
        releaseAudio()
        if log && wasRunning { add("Cancelled") }
    }

    func preview() {
        setSession(duck: true)
        play(sound)
    }

    func requestNotify() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
            DispatchQueue.main.async { if !ok { self.alsoNotify = false } }
        }
    }

    func clearLog() { log = []; UserDefaults.standard.set(log, forKey: "log") }

    // MARK: - private

    private func finish() {
        let late = planned.map { Date().timeIntervalSince($0) } ?? 0
        let where_ = UIApplication.shared.applicationState == .active ? "app open" : "phone locked / other app"
        setSession(duck: true)
        play(sound)
        add(String(format: "Sound played %.1fs late (%@)", late, where_))
        endDate = nil
        work = nil
        // Show 0:00 and stay there until the next timer (or Cancel) removes it.
        // (Ending it instead would make it leave the Dynamic Island at once.)
        if let a = activity {
            let done = ActivityContent(state: RestAttributes.ContentState(endDate: Date(), done: true), staleDate: nil)
            Task { await a.update(done) }
        }
    }

    private func play(_ s: RestSound) {
        var length = 3.0
        if let f = s.file, let url = Bundle.main.url(forResource: f, withExtension: "wav") {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.volume = 1
            player?.play()
            length = player?.duration ?? 3
        } else {
            let u = AVSpeechUtterance(string: "Rest over. Let's go!")
            u.rate = 0.5
            speech.speak(u)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + length + 0.7) { [weak self] in self?.releaseAudio() }
    }

    /// mixWithOthers keeps your music playing; duckOthers lowers it during the sound
    private func setSession(duck: Bool) {
        let s = AVAudioSession.sharedInstance()
        do {
            try s.setCategory(.playback, mode: .default, options: duck ? [.mixWithOthers, .duckOthers] : [.mixWithOthers])
            try s.setActive(true)
        } catch {
            add("Audio setup failed: \(error.localizedDescription)")
        }
    }

    private func releaseAudio() {
        guard endDate == nil else { return }   // a new timer is running
        keepAlive?.stop()
        keepAlive = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func startActivity(end: Date, total: Int) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            add("Dynamic Island: Live Activities are off for this app")
            return
        }
        do {
            let content = ActivityContent(state: RestAttributes.ContentState(endDate: end, done: false), staleDate: nil)
            activity = try Activity.request(attributes: RestAttributes(totalSeconds: total), content: content, pushType: nil)
        } catch {
            add("Dynamic Island failed: \(error.localizedDescription)")
        }
    }

    private func scheduleNotification(in seconds: Int) {
        let c = UNMutableNotificationContent()
        c.title = "Rest is over"
        c.body = "Time for your next set 💪"
        c.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(1, seconds)), repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "rest", content: c, trigger: trigger))
    }

    private func add(_ line: String) {
        let t = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        log.insert("\(t)  \(line)", at: 0)
        if log.count > 40 { log.removeLast(log.count - 40) }
        UserDefaults.standard.set(log, forKey: "log")
    }
}
