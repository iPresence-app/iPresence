import Foundation
import Combine

struct AppReleaseInfo: Equatable {
    let version: String
    let tagName: String
    let releaseURL: URL
    let title: String
}

/// Checks the latest GitHub release for iPresence-app/iPresence and notifies
/// the user when a newer version is available, linking straight to the release page.
@MainActor
final class UpdateChecker: ObservableObject {
    @Published private(set) var availableUpdate: AppReleaseInfo?
    @Published private(set) var isChecking = false
    @Published var showUpdateAlert = false
    @Published private(set) var statusMessage: String?

    private static let latestReleaseAPI = URL(string: "https://api.github.com/repos/iPresence-app/iPresence/releases/latest")!
    static let releasesPageURL = URL(string: "https://github.com/iPresence-app/iPresence/releases/latest")!

    private static let lastCheckKey = "updateChecker.lastCheckTimestamp"
    private static let dismissedVersionKey = "updateChecker.dismissedVersion"
    private static let autoCheckInterval: TimeInterval = 6 * 60 * 60 // 6 hours

    private let defaults = UserDefaults.standard

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    func checkForUpdates(manual: Bool = false) async {
        guard !isChecking else { return }

        if !manual {
            let lastCheck = defaults.double(forKey: Self.lastCheckKey)
            if lastCheck > 0, Date().timeIntervalSince1970 - lastCheck < Self.autoCheckInterval {
                return
            }
        }

        isChecking = true
        if manual {
            statusMessage = nil
        }
        defer { isChecking = false }

        var request = URLRequest(url: Self.latestReleaseAPI)
        request.timeoutInterval = 10
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("iPresence-iOS/\(currentVersion)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                if manual {
                    statusMessage = "Couldn't reach GitHub right now."
                }
                return
            }

            let decoded = try JSONDecoder().decode(GitHubReleaseResponse.self, from: data)
            defaults.set(Date().timeIntervalSince1970, forKey: Self.lastCheckKey)

            let remoteVersion = Self.normalizeVersion(decoded.tagName)
            let localVersion = Self.normalizeVersion(currentVersion)
            let releaseURL = URL(string: decoded.htmlURL) ?? Self.releasesPageURL

            if Self.isVersion(remoteVersion, newerThan: localVersion) {
                let info = AppReleaseInfo(
                    version: remoteVersion,
                    tagName: decoded.tagName,
                    releaseURL: releaseURL,
                    title: decoded.name?.isEmpty == false ? decoded.name! : "iPresence \(decoded.tagName)"
                )
                availableUpdate = info
                statusMessage = "Update available: v\(remoteVersion)"

                let dismissed = defaults.string(forKey: Self.dismissedVersionKey)
                if manual || dismissed != remoteVersion {
                    showUpdateAlert = true
                }
                Logger.shared.info("Update", "New version available: \(decoded.tagName) (installed: v\(localVersion))")
            } else {
                availableUpdate = nil
                if manual {
                    statusMessage = "You're up to date (v\(localVersion))."
                }
            }
        } catch {
            if manual {
                statusMessage = "Couldn't check for updates."
            }
        }
    }

    func dismissCurrentAlert() {
        if let version = availableUpdate?.version {
            defaults.set(version, forKey: Self.dismissedVersionKey)
        }
        showUpdateAlert = false
    }

    private static func normalizeVersion(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("v") || trimmed.hasPrefix("V") {
            return String(trimmed.dropFirst())
        }
        return trimmed
    }

    private static func isVersion(_ candidate: String, newerThan current: String) -> Bool {
        let lhs = candidate.split(separator: ".").map { Int($0.prefix(while: \.isNumber)) ?? 0 }
        let rhs = current.split(separator: ".").map { Int($0.prefix(while: \.isNumber)) ?? 0 }
        let count = max(lhs.count, rhs.count)
        for index in 0..<count {
            let a = index < lhs.count ? lhs[index] : 0
            let b = index < rhs.count ? rhs[index] : 0
            if a != b {
                return a > b
            }
        }
        return false
    }
}

private struct GitHubReleaseResponse: Decodable {
    let tagName: String
    let htmlURL: String
    let name: String?

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case htmlURL = "html_url"
        case name
    }
}