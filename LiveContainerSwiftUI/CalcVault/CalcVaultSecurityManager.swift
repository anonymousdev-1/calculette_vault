//
//  CalcVaultSecurityManager.swift
//  Calculatrice
//
//  Dual-Code Stealth Vault (Code App -> Direct Zero-Menu Launch | Code Admin -> Secret IPA & Cert Console)
//

import CryptoKit
import Foundation
import Security
import SwiftUI
import UIKit

enum CalcVaultScreenState: Equatable {
    case initialOnboarding
    case calculatorDecoy
    case adminConsole
}

enum NotesAppearanceMode: String, CaseIterable, Identifiable {
    case auto = "auto"
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: return "Automatique"
        case .light: return "Clair"
        case .dark: return "Sombre"
        }
    }

    var iconName: String {
        switch self {
        case .auto: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.stars.fill"
        }
    }

    var swiftUIColorScheme: ColorScheme? {
        switch self {
        case .auto: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var uiUserInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .auto: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@MainActor
final class CalcVaultSecurityManager: ObservableObject {
    static let shared = CalcVaultSecurityManager()

    @Published var screenState: CalcVaultScreenState = .calculatorDecoy
    @Published var showAppSwitcherShield: Bool = false
    @Published var isFirstImportSession: Bool = false
    @Published var isExternalImportInProgress: Bool = false

    @Published var appearanceMode: NotesAppearanceMode {
        didSet {
            UserDefaults.standard.set(appearanceMode.rawValue, forKey: Self.keyAppearanceMode)
            applyAppearanceToAllWindows(animated: true)
        }
    }

    private(set) var appCodeLength: Int = 4
    private(set) var adminCodeLength: Int = 4
    private var backgroundTimestamp: Date?

    private static let keychainService = "com.calcvault.stealth.dual.v1"
    private static let keychainAccount = "dual_codes_record"
    private static let fallbackFileName = "calcvault_dual_security.plist"
    private static let keyAppearanceMode = "CalcVault_AppearanceMode"

    private struct DualVaultRecord: Codable {
        let appSalt: String
        let appHash: String
        let appLength: Int
        let adminSalt: String
        let adminHash: String
        let adminLength: Int
    }

    private init() {
        let defaults = UserDefaults.standard
        // Default to Dark so the iOS Calculator looks 100% authentic out of the box, while letting user pick Auto/Light/Dark
        let savedMode = defaults.string(forKey: Self.keyAppearanceMode) ?? NotesAppearanceMode.dark.rawValue
        self.appearanceMode = NotesAppearanceMode(rawValue: savedMode) ?? .dark

        if let record = Self.readRecordStatic() {
            self.appCodeLength = record.appLength
            self.adminCodeLength = record.adminLength
            // ALWAYS boot 100% directly into the Calculator Decoy!
            self.screenState = .calculatorDecoy
        } else {
            self.screenState = .initialOnboarding
        }

        DispatchQueue.main.async { [weak self] in
            self?.applyAppearanceToAllWindows(animated: false)
        }
    }

    var isConfigured: Bool {
        loadRecord() != nil
    }

    // MARK: - Global Appearance Sync

    func applyAppearanceToAllWindows(animated: Bool = false) {
        let style = appearanceMode.uiUserInterfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            for window in ws.windows {
                if animated {
                    UIView.transition(with: window, duration: 0.2, options: .transitionCrossDissolve) {
                        window.overrideUserInterfaceStyle = style
                    }
                } else {
                    window.overrideUserInterfaceStyle = style
                }
            }
        }
    }

    // MARK: - Code Verification & Updates

    func verifyAppCode(_ candidate: String) -> Bool {
        guard let record = loadRecord() else { return false }
        let clean = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count == record.appLength, clean.allSatisfy(\.isNumber) else { return false }
        return Self.sha256Hex(salt: record.appSalt, code: clean) == record.appHash
    }

    func verifyAdminCode(_ candidate: String) -> Bool {
        guard let record = loadRecord() else { return false }
        let clean = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count == record.adminLength, clean.allSatisfy(\.isNumber) else { return false }
        return Self.sha256Hex(salt: record.adminSalt, code: clean) == record.adminHash
    }

    func completeInitialSetup(appCode: String, adminCode: String) -> Bool {
        let cleanApp = appCode.filter(\.isNumber)
        let cleanAdmin = adminCode.filter(\.isNumber)
        guard (4...10).contains(cleanApp.count),
              (4...10).contains(cleanAdmin.count),
              cleanApp != cleanAdmin else {
            return false
        }

        let appSalt = UUID().uuidString + "-" + String(UInt64.random(in: 100_000...999_999_999))
        let adminSalt = UUID().uuidString + "-" + String(UInt64.random(in: 100_000...999_999_999))

        let record = DualVaultRecord(
            appSalt: appSalt,
            appHash: Self.sha256Hex(salt: appSalt, code: cleanApp),
            appLength: cleanApp.count,
            adminSalt: adminSalt,
            adminHash: Self.sha256Hex(salt: adminSalt, code: cleanAdmin),
            adminLength: cleanAdmin.count
        )
        saveRecord(record)
        self.appCodeLength = cleanApp.count
        self.adminCodeLength = cleanAdmin.count
        self.isFirstImportSession = true

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
            self.screenState = .adminConsole
        }
        return true
    }

    func updateAppCode(_ newAppCode: String) -> Bool {
        let clean = newAppCode.filter(\.isNumber)
        guard (4...10).contains(clean.count),
              !verifyAdminCode(clean),
              let existing = loadRecord() else {
            return false
        }
        let newSalt = UUID().uuidString + "-" + String(UInt64.random(in: 100_000...999_999_999))
        let updated = DualVaultRecord(
            appSalt: newSalt,
            appHash: Self.sha256Hex(salt: newSalt, code: clean),
            appLength: clean.count,
            adminSalt: existing.adminSalt,
            adminHash: existing.adminHash,
            adminLength: existing.adminLength
        )
        saveRecord(updated)
        self.appCodeLength = clean.count
        return true
    }

    func updateAdminCode(_ newAdminCode: String) -> Bool {
        let clean = newAdminCode.filter(\.isNumber)
        guard (4...10).contains(clean.count),
              !verifyAppCode(clean),
              let existing = loadRecord() else {
            return false
        }
        let newSalt = UUID().uuidString + "-" + String(UInt64.random(in: 100_000...999_999_999))
        let updated = DualVaultRecord(
            appSalt: existing.appSalt,
            appHash: existing.appHash,
            appLength: existing.appLength,
            adminSalt: newSalt,
            adminHash: Self.sha256Hex(salt: newSalt, code: clean),
            adminLength: clean.count
        )
        saveRecord(updated)
        self.adminCodeLength = clean.count
        return true
    }

    // MARK: - Transitions & Scene Lifecycle

    func openAdminConsole() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.84)) {
            screenState = .adminConsole
        }
    }

    func lockToCalculator() {
        isFirstImportSession = false
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.85)) {
            screenState = .calculatorDecoy
        }
    }

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .inactive:
            if screenState == .adminConsole {
                showAppSwitcherShield = true
            }
        case .background:
            if screenState == .adminConsole {
                showAppSwitcherShield = true
                backgroundTimestamp = Date()
            }
        case .active:
            withAnimation(.easeOut(duration: 0.16)) {
                showAppSwitcherShield = false
            }
            if let bg = backgroundTimestamp {
                let elapsed = Date().timeIntervalSince(bg)
                backgroundTimestamp = nil
                // Lock Admin Console back to Calculator after 20s in background (unless importing a file/cert)
                if screenState == .adminConsole && !isExternalImportInProgress && elapsed > 20 {
                    screenState = .calculatorDecoy
                }
            }
        @unknown default:
            break
        }
    }

    // MARK: - Keychain + Fallback Persistence

    private static func sha256Hex(salt: String, code: String) -> String {
        let digest = SHA256.hash(data: Data("\(salt)::\(code)".utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static var fallbackURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent(fallbackFileName)
    }

    private func loadRecord() -> DualVaultRecord? {
        Self.readRecordStatic()
    }

    private static func readRecordStatic() -> DualVaultRecord? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess,
           let data = result as? Data,
           let decoded = try? PropertyListDecoder().decode(DualVaultRecord.self, from: data) {
            return decoded
        }

        if let data = try? Data(contentsOf: fallbackURL),
           let decoded = try? PropertyListDecoder().decode(DualVaultRecord.self, from: data) {
            return decoded
        }
        return nil
    }

    private func saveRecord(_ record: DualVaultRecord) {
        guard let data = try? PropertyListEncoder().encode(record) else { return }

        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: Self.keychainAccount
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: Self.keychainAccount,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        SecItemAdd(addQuery as CFDictionary, nil)
        try? data.write(to: Self.fallbackURL, options: .atomic)
    }
}

// MARK: - Shared Ambient Surface & Scroll Compatibility Helpers

struct NotesAmbientWallpaper: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(red: 0.05, green: 0.06, blue: 0.09), Color(red: 0.09, green: 0.10, blue: 0.14), Color(red: 0.04, green: 0.05, blue: 0.07)]
                    : [Color(red: 0.95, green: 0.96, blue: 0.98), Color(red: 0.98, green: 0.96, blue: 0.93), Color(red: 0.94, green: 0.95, blue: 0.98)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color.orange.opacity(colorScheme == .dark ? 0.12 : 0.10))
                .frame(width: 280, height: 280)
                .blur(radius: 85)
                .offset(x: 90, y: -220)
        }
    }
}

extension View {
    @ViewBuilder
    func notesHideScrollBackground() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollContentBackground(.hidden)
        } else {
            self
        }
    }
}
