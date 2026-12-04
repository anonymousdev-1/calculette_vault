//
//  LCTabView.swift
//  Calculatrice
//
//  Stealth Single-App Direct Launcher Root View:
//  - Cold Launch -> 100% Direct iOS 26 Calculator Decoy (Zero Menu, Zero Tabs)
//  - [Code App]= -> Instant Direct Full-Screen Launch of the Unique Hidden IPA
//  - [Code Admin]= -> Secret Admin Console (IPA, Certificate, Tweaks, Codes)
//

import Foundation
import Security
import SwiftUI
import UIKit

struct LCTabView: View {
    @State var errorShow = false
    @State var crashReportShow = false
    @State var errorInfo = ""

    @EnvironmentObject var sharedModel: SharedModel
    @EnvironmentObject var sceneDelegate: SceneDelegate
    @Environment(\.scenePhase) var scenePhase

    @ObservedObject private var vault = CalcVaultSecurityManager.shared
    @StateObject private var appController = SingleHiddenAppController()
    @StateObject var downloadHelper = DownloadHelper()
    @State var shouldToggleMainWindowOpen = false
    @State private var didRunAdminDiagnostics = false

    let pub = NotificationCenter.default.publisher(for: UIScene.didDisconnectNotification)

    var body: some View {
        ZStack {
            switch vault.screenState {
            case .initialOnboarding:
                CalcInitialOnboardingView()
                    .transition(.opacity)

            case .calculatorDecoy:
                IOS26CalculatorDecoyView()
                    .environmentObject(appController)
                    .transition(.opacity)

            case .adminConsole:
                StealthSingleAppAdminView()
                    .environmentObject(appController)
                    .transition(.opacity)
            }

            // App-Switcher Shield: If Admin Console was open when entering App Switcher, display Calculator mask!
            if vault.showAppSwitcherShield && vault.screenState == .adminConsole {
                IOS26CalculatorDecoyView()
                    .environmentObject(appController)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .zIndex(999)
            }
        }
        .preferredColorScheme(vault.appearanceMode.swiftUIColorScheme)
        .downloadAlert(helper: downloadHelper)
        .environmentObject(downloadHelper)
        .alert("Erreur", isPresented: $errorShow) {
            Button("OK", role: .cancel) {}
            Button("Copier") { copyError() }
        } message: {
            Text(errorInfo)
        }
        .sheet(isPresented: $crashReportShow) {
            NavigationView {
                ScrollView {
                    Text(errorInfo)
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        if #available(iOS 16.0, *) {
                            ShareLink(item: errorInfo)
                        } else {
                            Button("Copier") { copyError() }
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Fermer") { crashReportShow = false }
                    }
                }
                .navigationTitle("Rapport")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
        .task {
            vault.applyAppearanceToAllWindows()
            closeDuplicatedWindow()
            checkPrivateContainerBookmark()
            appController.attachDelegates(in: sharedModel)
        }
        .onChange(of: vault.appearanceMode) { _ in
            vault.applyAppearanceToAllWindows()
        }
        .onChange(of: vault.screenState) { state in
            // Only show developer/signing diagnostics inside Admin Console, never over the Calculator Decoy!
            if state == .adminConsole && !didRunAdminDiagnostics {
                didRunAdminDiagnostics = true
                checkTeamId()
                checkLastLaunchError()
                checkAndSaveBundleId()
                checkGetTaskAllow()
            }
        }
        .onChange(of: scenePhase) { newPhase in
            vault.handleScenePhase(newPhase)
        }
        .onReceive(pub) { out in
            if let scene1 = sceneDelegate.window?.windowScene,
               let scene2 = out.object as? UIWindowScene,
               scene1 == scene2 {
                if shouldToggleMainWindowOpen {
                    DataManager.shared.model.mainWindowOpened = false
                }
            }
        }
        .onOpenURL { url in
            dispatchURL(url: url)
        }
    }

    // MARK: - URL Callbacks (SideStore Certificate & Share Sheet IPA Import when in Admin Mode)

    func dispatchURL(url: URL) {
        if url.host?.lowercased() == "certificate",
           let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            let queryItems = comps.queryItems?.reduce(into: [String: String]()) { $0[$1.name.lowercased()] = $1.value } ?? [:]
            var rawCert = queryItems["cert"] ?? ""
            rawCert = rawCert.removingPercentEncoding ?? rawCert
            rawCert = rawCert.replacingOccurrences(of: " ", with: "+")
                .replacingOccurrences(of: "-", with: "+")
                .replacingOccurrences(of: "_", with: "/")
            while rawCert.count % 4 != 0 { rawCert += "=" }
            let rawPassword = queryItems["password"] ?? ""
            let password = rawPassword.removingPercentEncoding ?? rawPassword
            if let certData = Data(base64Encoded: rawCert, options: .ignoreUnknownCharacters), !certData.isEmpty {
                CVCertificateStore.storeCertificate(data: certData, password: password)
                CVCertificateRefreshSignal.shared.mark()
                NotificationCenter.default.post(name: Notification.Name("CalcCertificateImported"), object: "Certificat importé depuis SideStore. Signature prête ✅")
                Task {
                    await appController.reSignInstalledAppIfNeeded(sharedModel: sharedModel)
                }
            } else {
                NotificationCenter.default.post(name: Notification.Name("CalcCertificateImported"), object: "Le certificat reçu est invalide. Réessayez depuis SideStore.")
            }
            return
        }

        // Allow importing an IPA via Share Sheet ONLY if Admin Console is currently unlocked
        if url.isFileURL && vault.screenState == .adminConsole {
            Task {
                await appController.installSingleIPAFromURL(
                    urlString: url.absoluteString,
                    sharedModel: sharedModel,
                    downloadHelper: downloadHelper
                )
            }
        }
    }

    func closeDuplicatedWindow() {
        if let session = sceneDelegate.window?.windowScene?.session, DataManager.shared.model.mainWindowOpened {
            UIApplication.shared.requestSceneSessionDestruction(session, options: nil) { e in
                print(e)
            }
        } else {
            shouldToggleMainWindowOpen = true
        }
        DataManager.shared.model.mainWindowOpened = true
    }

    func checkLastLaunchError() {
        var errorStr = UserDefaults.standard.string(forKey: "error")
        if errorStr == nil && UserDefaults.standard.bool(forKey: "SigningInProgress") {
            errorStr = "lc.signer.crashDuringSignErr".loc
            UserDefaults.standard.removeObject(forKey: "SigningInProgress")
        }
        guard let errorStr else { return }
        UserDefaults.standard.removeObject(forKey: "error")
        errorInfo = errorStr
        crashReportShow = true
    }

    func copyError() {
        UIPasteboard.general.string = errorInfo
    }

    func checkTeamId() {
        if let certificateTeamId = UserDefaults.standard.string(forKey: "LCCertificateTeamId") {
            if DataManager.shared.model.multiLCStatus != 2 { return }
            guard let primaryLCTeamId = Bundle.main.infoDictionary?["PrimaryLiveContainerTeamId"] as? String else { return }
            if certificateTeamId != primaryLCTeamId {
                errorInfo = "lc.settings.multiLC.teamIdMismatch".loc
                errorShow = true
            }
            return
        }
        guard let currentTeamId = LCSharedUtils.teamIdentifier() else { return }
        UserDefaults.standard.set(currentTeamId, forKey: "LCCertificateTeamId")
    }

    func checkAndSaveBundleId() {
        if UserDefaults.standard.bool(forKey: "LCBundleIdChecked") { return }
        // Inside Note's the entitlements are Note's: the mismatch is expected and harmless.
        if CVCertificateStore.isNestedGuest() { return }
        let task = SecTaskCreateFromSelf(nil)
        guard let value = SecTaskCopyValueForEntitlement(task, "application-identifier" as CFString, nil),
              let appIdentifier = value.takeRetainedValue() as? String,
              let bundleId = Bundle.main.bundleIdentifier else {
            return
        }
        var correctBundleId = ""
        if appIdentifier.count > 11 {
            let startIndex = appIdentifier.index(appIdentifier.startIndex, offsetBy: 11)
            correctBundleId = String(appIdentifier[startIndex...])
        }
        if bundleId != correctBundleId {
            errorInfo = "lc.settings.bundleIdMismatch %@ %@".localizeWithFormat(bundleId, correctBundleId)
            errorShow = true
        }
        UserDefaults.standard.set(true, forKey: "LCBundleIdChecked")
    }

    func checkGetTaskAllow() {
        let task = SecTaskCreateFromSelf(nil)
        guard let value = SecTaskCopyValueForEntitlement(task, "get-task-allow" as CFString, nil),
              (value.takeRetainedValue() as? NSNumber)?.boolValue ?? false else {
            errorInfo = "lc.settings.notDevCert".loc
            errorShow = true
            return
        }
    }

    func checkPrivateContainerBookmark() {
        if sharedModel.multiLCStatus == 2 { return }
        if LCUtils.appGroupUserDefault.object(forKey: "LCLaunchExtensionPrivateDocBookmark") != nil { return }
        guard let bookmark = LCUtils.bookmark(for: LCPath.docPath) else { return }
        LCUtils.appGroupUserDefault.set(bookmark, forKey: "LCLaunchExtensionPrivateDocBookmark")
    }
}
