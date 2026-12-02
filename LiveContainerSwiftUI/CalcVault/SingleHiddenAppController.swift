//
//  SingleHiddenAppController.swift
//  Calculatrice
//
//  Single Hidden IPA Direct Launcher & Auto-PreSign Engine (Zero Menu Between Decoy & App)
//

import Foundation
import SwiftUI
import UIKit

@MainActor
final class SingleHiddenAppController: ObservableObject, LCAppModelDelegate {
    @Published var isInstalling: Bool = false
    @Published var installProgress: Float = 0.0
    @Published var installStatus: String = ""

    @Published var isDirectLaunching: Bool = false
    @Published var errorMessage: String? = nil

    @Published var jitLog: String = ""
    let jitAlert = YesNoHelper()
    let multitaskAlert = YesNoHelper()

    private var progressObserver: NSKeyValueObservation?

    func primaryApp(in sharedModel: SharedModel) -> LCAppModel? {
        if let app = sharedModel.apps.first {
            if app.delegate == nil { app.delegate = self }
            return app
        }
        if let hidden = sharedModel.hiddenApps.first {
            if hidden.delegate == nil { hidden.delegate = self }
            return hidden
        }
        return nil
    }

    func attachDelegates(in sharedModel: SharedModel) {
        for app in sharedModel.apps { app.delegate = self }
        for app in sharedModel.hiddenApps { app.delegate = self }
    }

    // MARK: - Instant Zero-Menu Direct Launch (Triggered by [Code App]= on Calculator)

    func launchHiddenAppDirectly(sharedModel: SharedModel) async {
        guard let app = primaryApp(in: sharedModel) else {
            // No IPA loaded yet -> open Admin Console so user can pick their IPA
            CalcVaultSecurityManager.shared.openAdminConsole()
            return
        }

        app.delegate = self

        // Calculatrice running inside Note's (nested LiveContainer): the host launches the app.
        if CVCertificateStore.isNestedGuest() && !LCSharedUtils.nestedHostCanLaunchApps() {
            errorMessage = "Calculatrice tourne dans un LiveContainer qui ne sait pas encore lancer ses apps. Mettez à jour Note's (2.1 ou plus) puis réessayez."
            return
        }

        isDirectLaunching = true
        defer { isDirectLaunching = false }

        do {
            // Do not gate behind biometric prompt since the secret calculator code was just verified
            app.appInfo.isLocked = false
            try await app.runApp(multitask: false)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Single-App IPA Installation & Automatic ZSign Pre-Signing

    nonisolated private func decompressArchive(_ path: String, _ destination: String, _ progress: Progress) async -> Int32 {
        extract(path, destination, progress)
    }

    func installSingleIPAFromPicker(_ tempFileURL: URL, sharedModel: SharedModel) async {
        CalcVaultSecurityManager.shared.isExternalImportInProgress = false
        do {
            isInstalling = true
            installProgress = 0.0
            installStatus = "Extraction de l'application…"
            try await installAndReplaceSingleIPA(tempFileURL, sharedModel: sharedModel)
            try? FileManager.default.removeItem(at: tempFileURL)
        } catch {
            errorMessage = error.localizedDescription
            isInstalling = false
        }
    }

    func installSingleIPAFromURL(
        urlString: String,
        sharedModel: SharedModel,
        downloadHelper: DownloadHelper
    ) async {
        if isInstalling { return }
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if trimmed.lowercased().hasPrefix("itms-services://") {
            await installFromITMSPlist(urlStr: trimmed, sharedModel: sharedModel, downloadHelper: downloadHelper)
            return
        }

        guard var targetURL = URL(string: trimmed) else {
            errorMessage = "URL invalide."
            return
        }

        isInstalling = true
        installProgress = 0.0
        installStatus = "Téléchargement de l'IPA…"

        if targetURL.isFileURL {
            let ext = targetURL.pathExtension.lowercased()
            guard ext == "ipa" || ext == "tipa" else {
                isInstalling = false
                errorMessage = "Le fichier doit être au format .ipa ou .tipa."
                return
            }
            var didAccess = false
            if !FileManager.default.isReadableFile(atPath: targetURL.path) {
                didAccess = targetURL.startAccessingSecurityScopedResource()
            }
            defer {
                if didAccess { targetURL.stopAccessingSecurityScopedResource() }
            }
            do {
                try await installAndReplaceSingleIPA(targetURL, sharedModel: sharedModel)
            } catch {
                errorMessage = error.localizedDescription
                isInstalling = false
            }
            return
        }

        do {
            let fm = FileManager.default
            let dest = fm.temporaryDirectory.appendingPathComponent(
                targetURL.lastPathComponent.isEmpty ? "downloaded_app.ipa" : targetURL.lastPathComponent
            )
            if fm.fileExists(atPath: dest.path) {
                try fm.removeItem(at: dest)
            }
            try await downloadHelper.download(url: targetURL, to: dest)
            if downloadHelper.cancelled {
                isInstalling = false
                return
            }
            try await installAndReplaceSingleIPA(dest, sharedModel: sharedModel)
            try? fm.removeItem(at: dest)
        } catch {
            errorMessage = error.localizedDescription
            isInstalling = false
        }
    }

    private func installFromITMSPlist(
        urlStr: String,
        sharedModel: SharedModel,
        downloadHelper: DownloadHelper
    ) async {
        guard let comps = URLComponents(string: urlStr),
              let plistParam = comps.queryItems?.first(where: { $0.name == "url" })?.value,
              let plistURL = URL(string: plistParam) else {
            errorMessage = "Lien itms-services invalide."
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: plistURL)
            guard let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
                  let items = plist["items"] as? [[String: Any]],
                  let assets = items.first?["assets"] as? [[String: Any]],
                  let ipaURL = assets.first(where: { ($0["kind"] as? String) == "software-package" })?["url"] as? String else {
                errorMessage = "Impossible d'extraire l'URL IPA du manifeste."
                return
            }
            await installSingleIPAFromURL(urlString: ipaURL, sharedModel: sharedModel, downloadHelper: downloadHelper)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func installAndReplaceSingleIPA(_ url: URL, sharedModel: SharedModel) async throws {
        let fm = FileManager.default
        let masterProgress = Progress.discreteProgress(totalUnitCount: 100)
        installProgress = 0.0
        installStatus = "Installation de \(url.deletingPathExtension().lastPathComponent)…"

        progressObserver = masterProgress.observe(\.fractionCompleted) { [weak self] p, _ in
            DispatchQueue.main.async {
                self?.installProgress = Float(p.fractionCompleted)
            }
        }

        let unzipProgress = Progress.discreteProgress(totalUnitCount: 100)
        masterProgress.addChild(unzipProgress, withPendingUnitCount: 75)

        let payloadPath = fm.temporaryDirectory.appendingPathComponent("Payload")
        if fm.fileExists(atPath: payloadPath.path) {
            try fm.removeItem(at: payloadPath)
        }

        guard await decompressArchive(url.path, fm.temporaryDirectory.path, unzipProgress) == 0 else {
            isInstalling = false
            throw "Impossible de décompresser l'archive .ipa."
        }

        let contents = try fm.contentsOfDirectory(atPath: payloadPath.path)
        guard let appBundleName = contents.first(where: { $0.hasSuffix(".app") }) else {
            try? fm.removeItem(at: payloadPath)
            isInstalling = false
            throw "Aucun bundle .app trouvé dans Payload."
        }

        let extractedAppPath = payloadPath.appendingPathComponent(appBundleName)
        guard let incomingInfo = LCAppInfo(bundlePath: extractedAppPath.path),
              let incomingBundleID = incomingInfo.bundleIdentifier() else {
            try? fm.removeItem(at: payloadPath)
            isInstalling = false
            throw "Info.plist illisible dans l'application."
        }

        // Enforce Single-App Architecture:
        // If an app with the same Bundle ID exists, preserve its containers/settings;
        // remove any other previously installed apps so ONLY ONE app remains!
        let allExisting = sharedModel.apps + sharedModel.hiddenApps
        let matchingExisting = allExisting.first(where: { $0.appInfo.bundleIdentifier() == incomingBundleID })

        for oldApp in allExisting where oldApp != matchingExisting {
            removeInstalledApp(oldApp, deleteContainers: true, sharedModel: sharedModel)
        }

        let relativeBundleName: String
        let destinationFolder: URL
        if let matchingExisting, let existingRel = matchingExisting.appInfo.relativeBundlePath {
            relativeBundleName = existingRel
            destinationFolder = matchingExisting.uiIsShared
                ? LCPath.lcGroupBundlePath.appendingPathComponent(existingRel)
                : LCPath.bundlePath.appendingPathComponent(existingRel)
            if fm.fileExists(atPath: destinationFolder.path) {
                try fm.removeItem(at: destinationFolder)
            }
        } else {
            relativeBundleName = "\(incomingBundleID.sanitizeNonACSII()).app"
            destinationFolder = LCPath.bundlePath.appendingPathComponent(relativeBundleName)
            if fm.fileExists(atPath: destinationFolder.path) {
                try fm.removeItem(at: destinationFolder)
            }
        }

        try fm.moveItem(at: extractedAppPath, to: destinationFolder)
        try? fm.removeItem(at: payloadPath)

        guard let finalInfo = LCAppInfo(bundlePath: destinationFolder.path) else {
            isInstalling = false
            throw "Échec d'initialisation du paquet installé."
        }
        finalInfo.relativeBundlePath = relativeBundleName

        // Pre-patch & pre-sign with ZSign right now so launching from Calculator is instant!
        installStatus = "Pré-signature ZSign pour lancement instantané…"
        var signErr: String? = nil
        var signOK = false
        await withUnsafeContinuation { cont in
            if LCUtils.appGroupUserDefault.bool(forKey: "LCDontSignApp") {
                finalInfo.dontSign = true
            }
            finalInfo.patchExecAndSignIfNeed(completionHandler: { ok, err in
                signOK = ok
                signErr = err
                cont.resume()
            }, progressHandler: { sp in
                if let sp {
                    masterProgress.addChild(sp, withPendingUnitCount: 25)
                }
            }, forceSign: false)
        }

        if let signErr, !signOK {
            errorMessage = signErr.loc
        }

        if let matchingExisting {
            LCAppModel.copy(fromApp: matchingExisting, toAppInfo: finalInfo)
        } else {
            finalInfo.spoofSDKVersion = true
        }
        finalInfo.installationDate = Date.now

        let newModel = LCAppModel(appInfo: finalInfo, delegate: self)
        sharedModel.apps.removeAll()
        sharedModel.hiddenApps.removeAll()
        sharedModel.apps.append(newModel)

        if let schemes = finalInfo.urlSchemes(), schemes.count > 0 {
            UserDefaults.lcShared().mutableArrayValue(forKey: "LCGuestURLSchemes")
                .addObjects(from: schemes as! [Any])
        }

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        isInstalling = false
    }

    func removeInstalledApp(_ app: LCAppModel, deleteContainers: Bool, sharedModel: SharedModel) {
        let fm = FileManager.default
        let containers = app.appInfo.containers
        if let bundlePath = app.appInfo.bundlePath() {
            try? fm.removeItem(atPath: bundlePath)
        }
        sharedModel.apps.removeAll { $0 == app }
        sharedModel.hiddenApps.removeAll { $0 == app }

        if deleteContainers {
            for c in containers {
                let uuid = c.folderName
                try? fm.removeItem(at: LCPath.dataPath.appendingPathComponent(uuid))
                LCUtils.removeAppKeychain(dataUUID: uuid)
                sharedModel.appDataFolderNames.removeAll { $0 == uuid }
            }
        }
    }

    func reSignInstalledAppIfNeeded(sharedModel: SharedModel) async {
        guard let app = primaryApp(in: sharedModel),
              CVCertificateStore.certificatePassword() != nil else { return }
        do {
            try await app.forceResign()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - LCAppModelDelegate

    nonisolated func closeNavigationView() {}

    nonisolated func changeAppVisibility(app: LCAppModel) {}

    func jitLaunch(appName: String, classicMode: UInt) async {
        await jitLaunch(withScript: "", appName: appName, classicMode: classicMode)
    }

    func jitLaunch(withScript script: String, appName: String, classicMode: UInt) async {
        jitLog = ""
        let jitTask = Task {
            let _ = await LCUtils.askForJIT(withScript: script, appName: appName, classicMode: classicMode) { msg in
                Task { @MainActor in
                    self.jitLog += "\(msg)\n"
                }
            }
        }
        guard let ok = await jitAlert.open(), ok else {
            UserDefaults.standard.removeObject(forKey: "selected")
            jitTask.cancel()
            return
        }
        LCSharedUtils.launchToGuestApp(withClassicMode: classicMode)
    }

    func jitLaunch(withPID pid: Int, withScript script: String?, appName: String) async {
        let encoded = script?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed).map { "&script-data=\($0)" } ?? ""
        if let bundleId = Bundle.main.bundleIdentifier,
           let url = URL(string: "stikjit://enable-jit?bundle-id=\(bundleId)&pid=\(pid)\(encoded)") {
            await UIApplication.shared.open(url)
        }
    }

    func showRunWhenMultitaskAlert() async -> Bool? {
        await multitaskAlert.open()
    }
}
