import AVFoundation
import Foundation
import Combine

/// Plays a tiny silent loop mixed with other audio (.mixWithOthers)
/// so iOS keeps iPresence alive while Apple Music plays in the background
/// — without requiring any paid entitlements.
///
/// Uses AVAudioPlayer (rather than a real-time AVAudioEngine render loop)
/// matched to the active hardware sample rate so it avoids resampling
/// glitches or audio crackling during Apple Music / Bluetooth playback.
@MainActor
final class KeepAliveService: ObservableObject {
    @Published private(set) var isActive = false

    private let audioQueue = DispatchQueue(label: "com.ipresence.keepalive.audio", qos: .utility)
    private var audioPlayer: AVAudioPlayer?
    private var interruptionObserver: NSObjectProtocol?
    private var isStarting = false
    private var generation = 0

    func start() {
        guard !isActive && !isStarting else { return }
        isStarting = true
        generation += 1
        let expectedGeneration = generation

        audioQueue.async { [weak self] in
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(
                    .playback,
                    mode: .default,
                    options: [.mixWithOthers]
                )
                try session.setActive(true)

                // Match the current hardware sample rate (e.g. 48000 Hz on AirPods / modern iPhones)
                // so iOS never has to perform continuous sample-rate conversion against Apple Music.
                let hardwareRate = session.sampleRate > 0 ? session.sampleRate : 48_000
                let wavData = Self.makeSilentWAV(sampleRate: Int(hardwareRate.rounded()), channels: 2, durationSeconds: 2)

                let player = try AVAudioPlayer(data: wavData, fileTypeHint: AVFileType.wav.rawValue)
                player.numberOfLoops = -1
                player.volume = 0.0
                player.prepareToPlay()
                let started = player.play()

                guard started else {
                    try? session.setActive(false, options: .notifyOthersOnDeactivation)
                    Task { @MainActor [weak self] in
                        guard let self, self.generation == expectedGeneration else { return }
                        self.isStarting = false
                        Logger.shared.warn("KeepAlive", "Silent audio player failed to start")
                    }
                    return
                }

                Task { @MainActor [weak self] in
                    guard let self else {
                        player.stop()
                        return
                    }
                    guard self.generation == expectedGeneration else {
                        self.audioQueue.async {
                            player.stop()
                            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                        }
                        return
                    }
                    self.audioPlayer = player
                    self.isStarting = false
                    self.isActive = true
                    self.registerInterruptionObserver()
                    Logger.shared.info("KeepAlive", "Background keep-alive started (\(Int(hardwareRate.rounded())) Hz silent loop)")
                }
            } catch {
                Task { @MainActor [weak self] in
                    guard let self, self.generation == expectedGeneration else { return }
                    self.isStarting = false
                    Logger.shared.warn("KeepAlive", "Failed to start keep-alive: \(error.localizedDescription)")
                }
            }
        }
    }

    func stop() {
        guard isActive || isStarting else { return }
        generation += 1
        isStarting = false

        if let observer = interruptionObserver {
            NotificationCenter.default.removeObserver(observer)
            interruptionObserver = nil
        }

        let currentPlayer = audioPlayer
        audioPlayer = nil
        isActive = false

        audioQueue.async {
            currentPlayer?.stop()
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        Logger.shared.info("KeepAlive", "Background keep-alive stopped")
    }

    private func registerInterruptionObserver() {
        guard interruptionObserver == nil else { return }
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self,
                  let info = notification.userInfo,
                  let rawType = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: rawType) else {
                return
            }

            if type == .ended {
                Task { @MainActor [weak self] in
                    guard let self, self.isActive else { return }
                    let expectedGeneration = self.generation
                    let player = self.audioPlayer
                    self.audioQueue.async { [weak self] in
                        try? AVAudioSession.sharedInstance().setActive(true)
                        player?.play()
                        Task { @MainActor [weak self] in
                            guard let self, self.generation == expectedGeneration, self.isActive else { return }
                            Logger.shared.info("KeepAlive", "Resumed after audio interruption")
                        }
                    }
                }
            }
        }
    }

    /// Generates a minimal, zeroed 16-bit PCM WAV buffer in memory.
    nonisolated private static func makeSilentWAV(sampleRate: Int, channels: Int, durationSeconds: Int) -> Data {
        let bitsPerSample = 16
        let bytesPerSample = bitsPerSample / 8
        let blockAlign = channels * bytesPerSample
        let byteRate = sampleRate * blockAlign
        let frameCount = sampleRate * durationSeconds
        let dataSize = frameCount * blockAlign
        let chunkSize = 36 + dataSize

        var data = Data(capacity: 44 + dataSize)

        func appendASCII(_ string: String) {
            data.append(contentsOf: string.utf8)
        }
        func appendUInt32(_ value: UInt32) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        func appendUInt16(_ value: UInt16) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        appendASCII("RIFF")
        appendUInt32(UInt32(chunkSize))
        appendASCII("WAVE")

        appendASCII("fmt ")
        appendUInt32(16) // PCM chunk size
        appendUInt16(1)  // Audio format: PCM
        appendUInt16(UInt16(channels))
        appendUInt32(UInt32(sampleRate))
        appendUInt32(UInt32(byteRate))
        appendUInt16(UInt16(blockAlign))
        appendUInt16(UInt16(bitsPerSample))

        appendASCII("data")
        appendUInt32(UInt32(dataSize))
        data.append(Data(count: dataSize)) // all zeros = silence

        return data
    }
}