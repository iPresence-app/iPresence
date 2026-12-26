import MediaPlayer
import SwiftUI
import UIKit

struct OnboardingView: View {
    @EnvironmentObject private var controller: RPCController
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var musicMonitor: MusicMonitor
    @EnvironmentObject private var socialSDK: DiscordSocialSDKService
    @EnvironmentObject private var lastFM: LastFMService

    let onFinish: () -> Void

    @State private var step = 0
    @State private var isMovingForward = true
    @State private var isRequestingMusic = false
    private let totalSteps = 4

    private var hasMusicAccess: Bool {
        musicMonitor.authorizationStatus == .authorized
    }

    private var stepTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: isMovingForward ? .trailing : .leading)
                .combined(with: .opacity),
            removal: .move(edge: isMovingForward ? .leading : .trailing)
                .combined(with: .opacity)
        )
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top progress indicator (no close / dismiss button — required on first boot)
                if step > 0 {
                    HStack {
                        Button {
                            goToStep(max(0, step - 1))
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text("Back")
                            }
                            .font(.subheadline.weight(.medium))
                        }

                        Spacer()

                        HStack(spacing: 6) {
                            ForEach(1..<totalSteps, id: \.self) { index in
                                Capsule()
                                    .fill(index <= step ? Color.accentColor : Color.secondary.opacity(0.25))
                                    .frame(width: index == step ? 22 : 8, height: 6)
                                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: step)
                            }
                        }

                        Spacer()

                        Text("\(step)/\(totalSteps - 1)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 44, alignment: .trailing)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                Spacer()

                ZStack {
                    switch step {
                    case 0:
                        welcomeStep
                            .id(0)
                            .transition(stepTransition)
                    case 1:
                        musicAccessStep
                            .id(1)
                            .transition(stepTransition)
                    case 2:
                        discordStep
                            .id(2)
                            .transition(stepTransition)
                    default:
                        scrobblingStep
                            .id(3)
                            .transition(stepTransition)
                    }
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: 480)
                .clipped()

                Spacer()

                bottomActionArea
                    .padding(.horizontal, 24)
                    .padding(.bottom, 28)
                    .frame(maxWidth: 480)
                    .animation(.easeInOut(duration: 0.25), value: step)
            }
        }
        .interactiveDismissDisabled(true)
    }

    private func goToStep(_ newStep: Int) {
        isMovingForward = newStep >= step
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            step = newStep
        }
    }

    // MARK: - Step 0: Welcome

    private var welcomeStep: some View {
        VStack(spacing: 18) {
            Image("LaunchLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 112, height: 112)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 14, y: 6)

            Text("Welcome to iPresence")
                .font(.system(size: 32, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            Text("Show what you're listening to on Apple Music right on your Discord profile — quick, simple, and private.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
        }
    }

    // MARK: - Step 1: Apple Music Access

    private var musicAccessStep: some View {
        VStack(spacing: 18) {
            stepIcon(
                systemName: hasMusicAccess ? "checkmark.circle.fill" : "music.note",
                color: hasMusicAccess ? .green : .pink
            )
            .animation(.spring(response: 0.35, dampingFraction: 0.78), value: hasMusicAccess)

            Text("Allow Music Access")
                .font(.title.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)

            Text("Tap the button below to give iPresence access to your Apple Music so it can read the song, artist, album, and cover art.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if hasMusicAccess {
                statusPill(text: "Apple Music Connected", systemImage: "checkmark.seal.fill", color: .green)
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            } else {
                Button {
                    Task {
                        isRequestingMusic = true
                        _ = await musicMonitor.requestAuthorization()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            isRequestingMusic = false
                        }
                    }
                } label: {
                    HStack {
                        if isRequestingMusic {
                            ProgressView()
                                .tint(.white)
                                .padding(.trailing, 4)
                        } else {
                            Image(systemName: "music.note")
                        }
                        Text("Allow Apple Music Access")
                            .font(.body.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(.pink)
                .disabled(isRequestingMusic)
                .transition(.opacity)

                if musicMonitor.authorizationStatus == .denied || musicMonitor.authorizationStatus == .restricted {
                    VStack(spacing: 6) {
                        Text("Access is turned off. Enable Media & Apple Music for iPresence in Settings.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        Button("Open iOS Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .font(.caption.weight(.semibold))
                    }
                    .padding(.top, 4)
                    .transition(.opacity)
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: hasMusicAccess)
    }

    // MARK: - Step 2: Discord Sign-In

    private var discordStep: some View {
        VStack(spacing: 18) {
            stepIcon(
                systemName: socialSDK.isAuthenticated ? "checkmark.circle.fill" : "person.badge.key.fill",
                color: socialSDK.isAuthenticated ? .green : Color(red: 0.345, green: 0.396, blue: 0.949)
            )
            .animation(.spring(response: 0.35, dampingFraction: 0.78), value: socialSDK.isAuthenticated)

            Text("Connect Discord")
                .font(.title.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)

            Text("Sign in with Discord so iPresence can display your live song status on your profile.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if socialSDK.isAuthenticated {
                statusPill(
                    text: socialSDK.connectedUsername.map { "Signed in as @\($0)" } ?? "Discord Connected",
                    systemImage: "checkmark.seal.fill",
                    color: .green
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            } else {
                Button {
                    Task {
                        await socialSDK.signIn()
                    }
                } label: {
                    HStack {
                        if socialSDK.isAuthenticating {
                            ProgressView()
                                .tint(.white)
                                .padding(.trailing, 4)
                            Text("Signing in…")
                                .font(.body.weight(.semibold))
                        } else {
                            Image(systemName: "person.badge.key.fill")
                            Text("Sign In with Discord")
                                .font(.body.weight(.semibold))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.345, green: 0.396, blue: 0.949))
                .disabled(socialSDK.isAuthenticating)
                .transition(.opacity)

                if let error = socialSDK.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: socialSDK.isAuthenticated)
    }

    // MARK: - Step 3: Scrobbling (Optional)

    private var scrobblingStep: some View {
        VStack(spacing: 18) {
            stepIcon(
                systemName: lastFM.isSignedIn ? "checkmark.circle.fill" : "waveform.path.ecg",
                color: lastFM.isSignedIn ? .green : .red
            )
            .animation(.spring(response: 0.35, dampingFraction: 0.78), value: lastFM.isSignedIn)

            Text("Scrobbling (Optional)")
                .font(.title.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)

            Text("Track every song you listen to automatically. Connect Last.fm now, or set up ListenBrainz / Libre.fm anytime in Settings.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if lastFM.isSignedIn {
                statusPill(
                    text: lastFM.username.isEmpty ? "Last.fm Connected" : "Signed in as @\(lastFM.username)",
                    systemImage: "checkmark.seal.fill",
                    color: .green
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            } else if lastFM.hasBuiltInLastFMCredentials {
                Button {
                    Task {
                        let ok = await lastFM.signInWithBuiltInLastFM()
                        if ok {
                            settings.lastFMUsername = lastFM.username
                            settings.lastFMEnabled = true
                        }
                    }
                } label: {
                    HStack {
                        if lastFM.isAuthenticating {
                            ProgressView()
                                .tint(.white)
                                .padding(.trailing, 4)
                            Text("Signing in…")
                                .font(.body.weight(.semibold))
                        } else {
                            Image(systemName: "music.note")
                            Text("Sign In with Last.fm")
                                .font(.body.weight(.semibold))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(lastFM.isAuthenticating)
                .transition(.opacity)

                if let error = lastFM.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.82), value: lastFM.isSignedIn)
    }

    // MARK: - Bottom Navigation Controls

    @ViewBuilder
    private var bottomActionArea: some View {
        switch step {
        case 0:
            Button {
                goToStep(1)
            } label: {
                Text("Get Started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)

        case 1:
            Button {
                goToStep(2)
            } label: {
                Text("Continue")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!hasMusicAccess)

        case 2:
            Button {
                goToStep(3)
            } label: {
                Text(socialSDK.isAuthenticated ? "Continue" : "Continue Without Discord")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(socialSDK.isAuthenticated ? .accentColor : .secondary)

        default:
            Button {
                onFinish()
            } label: {
                Text(lastFM.isSignedIn ? "Open Settings" : "Skip & Open Settings")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Helpers

    private func stepIcon(systemName: String, color: Color) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 40, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: 84, height: 84)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func statusPill(text: String, systemImage: String, color: Color) -> some View {
        Label(text, systemImage: systemImage)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(color.opacity(0.14), in: Capsule())
    }
}