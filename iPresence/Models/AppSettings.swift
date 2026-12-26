import Foundation
import Combine

enum PresenceNameStyle: String, CaseIterable, Identifiable {
    case artistName = "Artist Name"
    case trackTitle = "Track Title"
    case appleMusic = "Apple Music"
    case custom = "Custom"

    var id: String { rawValue }
}

enum StatusDisplayStyle: String, CaseIterable, Identifiable {
    case name = "Header / Artist Name"
    case state = "Subtitle"
    case details = "Song Title"

    var id: String { rawValue }

    /// Matches Discord_StatusDisplayTypes in cdiscord.h:
    /// 0 = Name, 1 = State, 2 = Details.
    var rawSDKValue: Int32 {
        switch self {
        case .name: return 0
        case .state: return 1
        case .details: return 2
        }
    }
}

enum StateFormatStyle: String, CaseIterable, Identifiable {
    case artistAndAlbum = "Artist — Album"
    case artistOnly = "Artist Only"
    case albumOnly = "Album Only"

    var id: String { rawValue }
}

@MainActor
final class AppSettings: ObservableObject {
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let presenceNameStyle = "presenceNameStyle"
        static let customPresenceName = "customPresenceName"
        static let statusDisplayStyle = "statusDisplayStyle"
        static let stateFormatStyle = "stateFormatStyle"
        static let didMigrateArtistDefaultV111 = "didMigrateArtistDefault_v1_1_1"
        static let clearWhenPaused = "clearWhenPaused"
        static let showAlbumArtwork = "showAlbumArtwork"
        static let showAnimatedArtwork = "showAnimatedArtwork"
        static let keepAliveEnabled = "keepAliveEnabled"
        static let autoConnect = "autoConnect"
        static let playbackRemindersEnabled = "playbackRemindersEnabled"
        static let showTimestamps = "showTimestamps"
        static let hasSeenSetupGuide = "hasSeenSetupGuide"
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let lastFMEnabled = "lastFMEnabled"
        static let lastFMUsername = "lastFMUsername"
        static let listenBrainzEnabled = "listenBrainzEnabled"
    }

    @Published var presenceNameStyle: PresenceNameStyle {
        didSet { defaults.set(presenceNameStyle.rawValue, forKey: Keys.presenceNameStyle) }
    }

    @Published var customPresenceName: String {
        didSet { defaults.set(customPresenceName, forKey: Keys.customPresenceName) }
    }

    @Published var statusDisplayStyle: StatusDisplayStyle {
        didSet { defaults.set(statusDisplayStyle.rawValue, forKey: Keys.statusDisplayStyle) }
    }

    @Published var stateFormatStyle: StateFormatStyle {
        didSet { defaults.set(stateFormatStyle.rawValue, forKey: Keys.stateFormatStyle) }
    }

    @Published var clearWhenPaused: Bool {
        didSet { defaults.set(clearWhenPaused, forKey: Keys.clearWhenPaused) }
    }

    @Published var showAlbumArtwork: Bool {
        didSet { defaults.set(showAlbumArtwork, forKey: Keys.showAlbumArtwork) }
    }

    @Published var showAnimatedArtwork: Bool {
        didSet { defaults.set(showAnimatedArtwork, forKey: Keys.showAnimatedArtwork) }
    }

    @Published var keepAliveEnabled: Bool {
        didSet { defaults.set(keepAliveEnabled, forKey: Keys.keepAliveEnabled) }
    }

    @Published var autoConnect: Bool {
        didSet { defaults.set(autoConnect, forKey: Keys.autoConnect) }
    }

    @Published var playbackRemindersEnabled: Bool {
        didSet { defaults.set(playbackRemindersEnabled, forKey: Keys.playbackRemindersEnabled) }
    }

    @Published var showTimestamps: Bool {
        didSet { defaults.set(showTimestamps, forKey: Keys.showTimestamps) }
    }

    @Published var hasSeenSetupGuide: Bool {
        didSet { defaults.set(hasSeenSetupGuide, forKey: Keys.hasSeenSetupGuide) }
    }

    @Published var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding) }
    }

    @Published var lastFMEnabled: Bool {
        didSet { defaults.set(lastFMEnabled, forKey: Keys.lastFMEnabled) }
    }

    @Published var lastFMUsername: String {
        didSet { defaults.set(lastFMUsername.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Keys.lastFMUsername) }
    }

    @Published var listenBrainzEnabled: Bool {
        didSet { defaults.set(listenBrainzEnabled, forKey: Keys.listenBrainzEnabled) }
    }

    init() {
        var initialNameStyle = PresenceNameStyle(rawValue: defaults.string(forKey: Keys.presenceNameStyle) ?? "") ?? .artistName
        var initialStatusDisplay = StatusDisplayStyle(rawValue: defaults.string(forKey: Keys.statusDisplayStyle) ?? "") ?? .name

        // One-time migration so existing installs switch from the old hardcoded Song Title / Apple Music defaults to Artist Name.
        if !defaults.bool(forKey: Keys.didMigrateArtistDefaultV111) {
            initialNameStyle = .artistName
            initialStatusDisplay = .name
            defaults.set(initialNameStyle.rawValue, forKey: Keys.presenceNameStyle)
            defaults.set(initialStatusDisplay.rawValue, forKey: Keys.statusDisplayStyle)
            defaults.set(true, forKey: Keys.didMigrateArtistDefaultV111)
        }

        self.presenceNameStyle = initialNameStyle
        self.customPresenceName = defaults.string(forKey: Keys.customPresenceName) ?? "Apple Music"
        self.statusDisplayStyle = initialStatusDisplay
        self.stateFormatStyle = StateFormatStyle(rawValue: defaults.string(forKey: Keys.stateFormatStyle) ?? "") ?? .artistAndAlbum
        self.clearWhenPaused = defaults.object(forKey: Keys.clearWhenPaused) as? Bool ?? true
        self.showAlbumArtwork = defaults.object(forKey: Keys.showAlbumArtwork) as? Bool ?? true
        self.showAnimatedArtwork = defaults.object(forKey: Keys.showAnimatedArtwork) as? Bool ?? true
        self.keepAliveEnabled = defaults.object(forKey: Keys.keepAliveEnabled) as? Bool ?? true
        self.autoConnect = defaults.object(forKey: Keys.autoConnect) as? Bool ?? true
        self.playbackRemindersEnabled = defaults.object(forKey: Keys.playbackRemindersEnabled) as? Bool ?? true
        self.showTimestamps = defaults.object(forKey: Keys.showTimestamps) as? Bool ?? true
        self.hasSeenSetupGuide = defaults.bool(forKey: Keys.hasSeenSetupGuide)
        self.hasCompletedOnboarding = defaults.bool(forKey: Keys.hasCompletedOnboarding)
        self.lastFMEnabled = defaults.object(forKey: Keys.lastFMEnabled) as? Bool ?? false
        self.lastFMUsername = defaults.string(forKey: Keys.lastFMUsername) ?? ""
        self.listenBrainzEnabled = defaults.object(forKey: Keys.listenBrainzEnabled) as? Bool ?? false

        // Clean up any leftover UserDefaults keys from legacy connection modes.
        for legacyKey in [
            "discordConnectionMode",
            "applicationID",
            "keepMobileNotifications",
            "discordStatus",
            "defaultLargeImageKey",
            "discordWebhookMessageID"
        ] {
            defaults.removeObject(forKey: legacyKey)
        }
    }

    func resolvedPresenceName(for track: TrackInfo) -> String {
        switch presenceNameStyle {
        case .appleMusic:
            return "Apple Music"
        case .trackTitle:
            return track.title.isEmpty ? "Apple Music" : track.title
        case .artistName:
            return track.artist.isEmpty ? "Apple Music" : track.artist
        case .custom:
            let trimmed = customPresenceName.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Apple Music" : trimmed
        }
    }

    func resolvedStatusDisplayText(for track: TrackInfo) -> String {
        switch statusDisplayStyle {
        case .name:
            return resolvedPresenceName(for: track)
        case .state:
            return resolvedState(for: track)
        case .details:
            return track.title.isEmpty ? resolvedPresenceName(for: track) : track.title
        }
    }

    func resolvedState(for track: TrackInfo) -> String {
        let artist = track.artist.isEmpty ? "Unknown Artist" : track.artist
        let album = track.album.isEmpty ? "" : track.album
        switch stateFormatStyle {
        case .artistAndAlbum:
            return album.isEmpty ? artist : "\(artist) — \(album)"
        case .artistOnly:
            return artist
        case .albumOnly:
            return album.isEmpty ? artist : album
        }
    }
}