//
//  StealthSingleAppAdminView.swift
//  Calculatrice
//
//  Secret Console (Opened ONLY via [Code Admin]=) to Manage the Single Hidden IPA, Certificate & Codes
//

import Foundation
import Security
import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor
final class CVCertificateRefreshSignal {
    static let shared = CVCertificateRefreshSignal()
    private(set) var received = false
    func mark() { received = true }
    func reset() { received = false }
}

struct StealthSingleAppAdminView: View {
    @EnvironmentObject private var sharedModel: SharedModel
    @EnvironmentObject private var appController: SingleHiddenAppController
    @EnvironmentObject private var downloadHelper: DownloadHelper
    @ObservedObject private var vault = CalcVaultSecurityManager.shared
    @Environment(\.colorScheme) private var colorScheme

    @AppStorage("darkModeIcon", store: LCUtils.appGroupUserDefault) private var darkModeIcon = false
    @AppStorage("LCDontSignApp", store: LCUtils.appGroupUserDefault) private var dontSignApp = false
    @AppStorage("LCJITEnablerType", store: LCUtils.appGroupUserDefault) private var jitEnabler: JITEnablerType = .SideJITServer

    @State private var choosingIPA = false
    @State private var showAppSettingsSheet = false
    @State private var showDeleteConfirm = false
    @State private var editingCodeKind: SingleCodeUpdateModal.TargetKind? = nil

    @State private var certificateDataFound = false
    @State private var cascadeTargetLabel: String? = nil
    @State private var cascadeCancelled = false
    @State private var store: Store = .Unknown
    @State private var statusBanner: String? = nil

    @StateObject private var urlInstallInput = InputHelper()
    @StateObject private var certificateImportAlert = YesNoHelper()
    @StateObject private var certificateImportFromSideStoreAlert = YesNoHelper()
    @StateObject private var certificateRemoveAlert = YesNoHelper()
    @StateObject private var certificateFileAlert = AlertHelper<URL>()
    @StateObject private var certificatePasswordAlert = InputHelper()

    private let storeName = LCUtils.getStoreName()

    init() {
        _certificateDataFound = State(initialValue: CVCertificateStore.certificatePassword() != nil)
        _store = State(initialValue: LCUtils.store())
    }

    private var installedApp: LCAppModel? {
        appController.primaryApp(in: sharedModel)
    }

    var body: some View {
        NavigationView {
            ZStack {
                NotesAmbientWallpaper()

                List {
                    // Welcome Banner right after Initial Setup
                    if vault.isFirstImportSession {
                        Section {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Configuration prête", systemImage: "checkmark.seal.fill")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundColor(.green)

                                Text("Importez votre certificat JIT-Less puis votre fichier .ipa unique ci-dessous. Ensuite, appuyez sur « Calculatrice » : dès que vous taperez votre Code App suivi de « = », l'application s'ouvrira directement en plein écran sans aucun menu.")
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 6)
                        }
                    }

                    // MARK: 1. Unique Hidden App Card
                    Section {
                        if appController.isInstalling {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    ProgressView()
                                        .tint(.orange)
                                    Text(appController.installStatus.loc)
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    Spacer()
                                    Text("\(Int(appController.installProgress * 100)) %")
                                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(.secondary)
                                }
                                ProgressView(value: appController.installProgress, total: 1.0)
                                    .tint(.orange)
                            }
                            .padding(.vertical, 8)
                        }

                        if let app = installedApp {
                            installedSingleAppCard(app)

                            Button {
                                Task {
                                    await appController.launchHiddenAppDirectly(sharedModel: sharedModel)
                                }
                            } label: {
                                rowLabel(
                                    icon: "play.fill",
                                    color: Color(red: 1.0, green: 0.60, blue: 0.04),
                                    title: "Tester le lancement direct maintenant"
                                )
                            }

                            Button {
                                showAppSettingsSheet = true
                            } label: {
                                rowLabel(
                                    icon: "slider.horizontal.3",
                                    color: .blue,
                                    title: "Options avancées de l'app (Conteneur, Tweaks)"
                                )
                            }

                            Button {
                                vault.isExternalImportInProgress = true
                                choosingIPA = true
                            } label: {
                                rowLabel(
                                    icon: "arrow.triangle.2.circlepath",
                                    color: .indigo,
                                    title: "Remplacer par un autre fichier .ipa"
                                )
                            }

                            Button {
                                Task { await promptInstallFromURL() }
                            } label: {
                                rowLabel(
                                    icon: "link.badge.plus",
                                    color: .teal,
                                    title: "Remplacer depuis une URL directe"
                                )
                            }

                            Button(role: .destructive) {
                                showDeleteConfirm = true
                            } label: {
                                rowLabel(
                                    icon: "trash.fill",
                                    color: .red,
                                    title: "Supprimer l'application masquée"
                                )
                            }
                        } else {
                            // Empty Single-App Slot
                            VStack(spacing: 14) {
                                Image(systemName: "app.badge.checkmark.fill")
                                    .font(.system(size: 38))
                                    .foregroundColor(Color(red: 1.0, green: 0.60, blue: 0.04))

                                VStack(spacing: 4) {
                                    Text("Aucune application masquée")
                                        .font(.system(size: 17, weight: .bold, design: .rounded))
                                    Text("Choisissez l'unique application .ipa qui se lancera directement dès la saisie de votre Code App sur la calculatrice.")
                                        .font(.system(size: 13))
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                }

                                Button {
                                    vault.isExternalImportInProgress = true
                                    choosingIPA = true
                                } label: {
                                    Label("Importer un fichier .IPA / .TIPA", systemImage: "doc.badge.plus")
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(
                                            LinearGradient(
                                                colors: [Color(red: 1.0, green: 0.62, blue: 0.08), Color(red: 0.94, green: 0.45, blue: 0.02)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        )
                                }
                                .buttonStyle(.plain)

                                Button {
                                    Task { await promptInstallFromURL() }
                                } label: {
                                    Label("Installer depuis une URL", systemImage: "link")
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundColor(.orange)
                                }
                                .buttonStyle(.plain)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                        }
                    } header: {
                        Text("Application Unique Masquée")
                    } footer: {
                        Text("L'application est pré-signée dès l'import afin que « Code App + = » sur la calculatrice la lance immédiatement sans aucun écran intermédiaire.")
                    }

                    // MARK: 2. JIT-Less Signing & Certificate
                    Section {
                        HStack {
                            rowLabel(
                                icon: certificateDataFound ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                                color: certificateDataFound ? .green : .orange,
                                title: "Certificat JIT-Less"
                            )
                            Spacer()
                            Text(certificateDataFound ? "Actif" : "À configurer")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(certificateDataFound ? .green : .orange)
                        }

                        Button {
                            Task { await importCertificateFile() }
                        } label: {
                            rowLabel(
                                icon: "doc.badge.key.fill",
                                color: .blue,
                                title: certificateDataFound ? "Remplacer le certificat (.p12)" : "Importer un certificat (.p12)"
                            )
                        }
                        if certificateDataFound {
                            Button(role: .destructive) {
                                Task { await removeCertificate() }
                            } label: {
                                rowLabel(icon: "trash.fill", color: .red, title: "Supprimer le certificat")
                            }
                        }

                        if CVCertificateStore.isNestedGuest() {
                            Button {
                                refreshCertificateFromHost()
                            } label: {
                                rowLabel(
                                    icon: "arrow.triangle.2.circlepath.circle.fill",
                                    color: .indigo,
                                    title: "Reprendre le certificat de Note's"
                                )
                            }
                        }
                        if store == .AltStore || store == .SideStore || CVCertificateStore.isNestedGuest() {
                            Button {
                                Task { await importCertificateFromSideStore() }
                            } label: {
                                rowLabel(
                                    icon: "arrow.triangle.2.circlepath.circle.fill",
                                    color: .indigo,
                                    title: certificateDataFound
                                        ? "Actualiser depuis \(storeName)"
                                        : "Importer depuis \(storeName)"
                                )
                            }
                        }

                        if let target = cascadeTargetLabel {
                            HStack(spacing: 10) {
                                ProgressView()
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Test vers \(target)…")
                                        .font(.system(size: 14, weight: .semibold))
                                    Text("\(storeName) renouvelle le certificat (60 s max par cible), puis revient automatiquement.")
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Button("Annuler") { cascadeCancelled = true }
                                    .font(.system(size: 13, weight: .semibold))
                            }
                        }

                        NavigationLink {
                            LCJITLessDiagnoseView()
                        } label: {
                            rowLabel(icon: "stethoscope", color: .mint, title: "Diagnostic JIT-Less")
                        }
                    } header: {
                        Text("Signature Locale Sans Ordinateur")
                    } footer: {
                        if CVCertificateStore.isNestedGuest() && certificateDataFound && !CVCertificateStore.certificateMatchesRunningApp() {
                            Text("⚠️ Le certificat trouvé n'appartient pas au même compte que Note's : la signature échouera. Importez le certificat de SideStore dans Note's, puis touchez « Reprendre le certificat de Note's ».")
                                .foregroundColor(.orange)
                        } else if CVCertificateStore.isNestedGuest() {
                            Text(CVCertificateStore.isCertificateFromHost()
                                 ? "Calculatrice tourne dans Note's : la signature utilise automatiquement le certificat de Note's."
                                 : "Calculatrice tourne dans Note's : importez d'abord le certificat dans Note's (Réglages › Certificat), puis touchez « Reprendre le certificat de Note's ».")
                        } else {
                            Text("« Actualiser depuis \(storeName) » ouvre \(storeName), qui vous renvoie automatiquement dans Calculatrice avec le certificat.")
                        }
                    }

                    // MARK: 3. Optional Tweaks & Storage
                    Section {
                        NavigationLink {
                            CalcLanguageListView()
                        } label: {
                            HStack {
                                rowLabel(icon: "globe", color: .blue, title: "Langue")
                                Spacer()
                                Text(verbatim: CalcLanguageManager.currentDisplayName)
                                    .font(.system(size: 15))
                                    .foregroundColor(.secondary)
                            }
                        }
                        NavigationLink {
                            ModernTweakFolderScreen(baseUrl: LCPath.tweakPath, isRoot: true)
                        } label: {
                            rowLabel(icon: "wrench.and.screwdriver.fill", color: .purple, title: "Tweaks (.dylib / .deb / .framework)")
                        }

                        NavigationLink {
                            LCDataManagementView()
                        } label: {
                            rowLabel(icon: "externaldrive.fill.badge.timemachine", color: .cyan, title: "Sauvegardes & Données")
                        }
                    } header: {
                        Text("Extensions & Données")
                    }

                    // MARK: 4. Appearance & Dual Secret Codes
                    Section {
                        HStack(spacing: 10) {
                            ForEach(NotesAppearanceMode.allCases) { mode in
                                let selected = vault.appearanceMode == mode
                                Button {
                                    UISelectionFeedbackGenerator().selectionChanged()
                                    vault.appearanceMode = mode
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: mode.iconName)
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundColor(selected ? .orange : .secondary)
                                        Text(mode.title.loc)
                                            .font(.system(size: 12, weight: selected ? .bold : .medium, design: .rounded))
                                            .foregroundColor(selected ? .primary : .secondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(selected ? Color.orange.opacity(0.14) : Color.primary.opacity(0.05))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(selected ? Color.orange : Color.clear, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)

                        Button {
                            editingCodeKind = .appCode
                        } label: {
                            HStack {
                                rowLabel(icon: "bolt.fill", color: .orange, title: "Modifier le Code App (Lancement direct)")
                                Spacer()
                                Text("\(vault.appCodeLength) chiffres")
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)
                            }
                        }

                        Button {
                            editingCodeKind = .adminCode
                        } label: {
                            HStack {
                                rowLabel(icon: "key.fill", color: .blue, title: "Modifier le Code Admin (Ce panneau)")
                                Spacer()
                                Text("\(vault.adminCodeLength) chiffres")
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)
                            }
                        }
                    } header: {
                        Text("Thème & Codes Secrets")
                    } footer: {
                        Text(verbatim: "Calculatrice v" + SupportLinks.appVersion + " • LiveContainer")
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 10)
                    }

                    // Tout en bas : soutien Ko-fi + GitHub
                    SupportLinksSection()
                }
                .listStyle(.insetGrouped)
                .notesHideScrollBackground()
            }
            .navigationTitle("Administration")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        vault.lockToCalculator()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("Calculatrice")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(red: 1.0, green: 0.60, blue: 0.04), in: Capsule())
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            certificateDataFound = (CVCertificateStore.certificatePassword() != nil)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("CalcCertificateImported"))) { obj in
            certificateDataFound = (CVCertificateStore.certificatePassword() != nil)
            vault.isExternalImportInProgress = false
            if let msg = obj.object as? String {
                statusBanner = msg
            }
        }
        .betterFileImporter(
            isPresented: $choosingIPA,
            types: [.ipa, .tipa],
            multiple: false,
            callback: { urls in
                if let first = urls.first {
                    Task {
                        await appController.installSingleIPAFromPicker(first, sharedModel: sharedModel)
                    }
                }
            },
            onDismiss: {
                choosingIPA = false
                vault.isExternalImportInProgress = false
            }
        )
        .betterFileImporter(
            isPresented: $certificateFileAlert.show,
            types: [.p12],
            multiple: false,
            callback: { urls in certificateFileAlert.close(result: urls.first) },
            onDismiss: {
                certificateFileAlert.close(result: nil)
                vault.isExternalImportInProgress = false
            }
        )
        .textFieldAlert(
            isPresented: $urlInstallInput.show,
            title: "Installer une IPA depuis une URL",
            text: $urlInstallInput.initVal,
            placeholder: "https://exemple.com/app.ipa",
            action: { urlInstallInput.close(result: $0) },
            actionCancel: { _ in urlInstallInput.close(result: nil) }
        )
        .textFieldAlert(
            isPresented: $certificatePasswordAlert.show,
            title: "Mot de passe du certificat .p12",
            text: $certificatePasswordAlert.initVal,
            placeholder: "Mot de passe",
            action: { certificatePasswordAlert.close(result: $0) },
            actionCancel: { _ in
                certificatePasswordAlert.close(result: nil)
                certificatePasswordAlert.show = false
            }
        )
        .alert("Importer un certificat .p12", isPresented: $certificateImportAlert.show) {
            Button("Continuer") { certificateImportAlert.close(result: true) }
            Button("Annuler", role: .cancel) { certificateImportAlert.close(result: false) }
        } message: {
            Text("Sélectionnez votre fichier .p12 développeur pour signer votre application masquée localement.")
        }
        .alert("Importer depuis SideStore", isPresented: $certificateImportFromSideStoreAlert.show) {
            Button("Importer") { certificateImportFromSideStoreAlert.close(result: true) }
            Button("Annuler", role: .cancel) { certificateImportFromSideStoreAlert.close(result: false) }
        } message: {
            Text("Récupérer automatiquement le certificat actif de SideStore ?")
        }
        .alert("Supprimer le certificat ?", isPresented: $certificateRemoveAlert.show) {
            Button("Supprimer", role: .destructive) { certificateRemoveAlert.close(result: true) }
            Button("Annuler", role: .cancel) { certificateRemoveAlert.close(result: false) }
        }
        .alert("Supprimer l'application masquée ?", isPresented: $showDeleteConfirm) {
            Button("Supprimer tout", role: .destructive) {
                if let app = installedApp {
                    appController.removeInstalledApp(app, deleteContainers: true, sharedModel: sharedModel)
                }
            }
            Button("Garder les sauvegardes") {
                if let app = installedApp {
                    appController.removeInstalledApp(app, deleteContainers: false, sharedModel: sharedModel)
                }
            }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Voulez-vous également effacer les données locales de cette application ?")
        }
        .alert("Information", isPresented: Binding(
            get: { statusBanner != nil },
            set: { if !$0 { statusBanner = nil } }
        )) {
            Button("OK", role: .cancel) { statusBanner = nil }
        } message: {
            Text((statusBanner ?? "").loc)
        }
        .sheet(isPresented: $showAppSettingsSheet) {
            if let app = installedApp {
                NavigationView {
                    LCAppSettingsView(model: app)
                        .navigationTitle(app.displayName)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Fermer") { showAppSettingsSheet = false }
                            }
                        }
                }
            }
        }
        .sheet(item: $editingCodeKind) { kind in
            SingleCodeUpdateModal(kind: kind) {
                statusBanner = (kind == .appCode)
                    ? "Code App mis à jour."
                    : "Code Admin mis à jour."
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private func installedSingleAppCard(_ app: LCAppModel) -> some View {
        let iconImg = app.appInfo.iconIsDarkIcon(darkModeIcon) ?? UIImage(systemName: "app.fill")!
        HStack(spacing: 14) {
            Image(uiImage: iconImg)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fill)
                .scaleEffect(1.10)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                .shadow(color: Color.black.opacity(0.18), radius: 6, x: 0, y: 3)

            VStack(alignment: .leading, spacing: 4) {
                Text(app.displayName)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .lineLimit(1)

                Text("\(app.appInfo.version() ?? "1.0") • \(app.appInfo.bundleIdentifier() ?? "")")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                HStack(spacing: 5) {
                    Image(systemName: app.isSigningInProgress ? "hourglass" : "bolt.horizontal.circle.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.green)
                    Text(app.isSigningInProgress ? "Signature ZSign en cours…" : "Prête • Ouverture directe (Code + =)")
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundColor(.green)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
    }

    private func rowLabel(icon: String, color: Color, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 29, height: 29)
                .background(color, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            Text(title.loc)
                .font(.system(size: 15.5))
                .foregroundColor(.primary)
        }
    }

    // MARK: - Actions

    private func promptInstallFromURL() async {
        guard let str = await urlInstallInput.open(), !str.isEmpty else { return }
        await appController.installSingleIPAFromURL(
            urlString: str,
            sharedModel: sharedModel,
            downloadHelper: downloadHelper
        )
    }

    private func importCertificateFile() async {
        guard let confirm = await certificateImportAlert.open(), confirm else { return }
        vault.isExternalImportInProgress = true
        guard let certURL = await certificateFileAlert.open() else {
            vault.isExternalImportInProgress = false
            return
        }
        vault.isExternalImportInProgress = false
        guard let pwd = await certificatePasswordAlert.open() else { return }

        do {
            let data = try Data(contentsOf: certURL)
            guard LCUtils.getCertTeamId(withKeyData: data, password: pwd) != nil else {
                statusBanner = "Certificat .p12 ou mot de passe invalide."
                return
            }
            saveCertificateAndPreSign(data: data, password: pwd)
        } catch {
            statusBanner = error.localizedDescription
        }
    }

    private func importCertificateFromSideStore() async {
        vault.isExternalImportInProgress = true
        defer {
            DispatchQueue.main.asyncAfter(deadline: .now() + 180) {
                vault.isExternalImportInProgress = false
            }
        }

        // Cascade: SideStore renews the certificate, then calls back
        // 1. Calculatrice itself, 2. Note's, 3. LiveContainer — each attempt
        // only runs when the previous one produced nothing.
        if await refreshCertificateViaCallbackCascade() { return }

        // Fallback: grab the certificate SideStore already holds (embedded
        // container / keychain), without asking SideStore to renew.
        if UserDefaults.cv_sideStoreExist() {
            let serviceCandidates = [
                Bundle.main.bundleIdentifier ?? "com.anonymousdev-1.calculette-vault",
                "com.kdt.livecontainer",
                "com.SideStore.SideStore",
                "com.rileytestut.AltStore",
            ]
            var item: CFTypeRef?
            var found = false
            for service in serviceCandidates {
                let query: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrAccount as String: "signingCertificate",
                    kSecReturnData as String: true,
                    kSecMatchLimit as String: kSecMatchLimitOne,
                    kSecAttrService as String: service,
                    kSecAttrSynchronizable as String: kSecAttrSynchronizableAny
                ]
                if SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
                   item is Data {
                    found = true
                    break
                }
            }
            guard found, let data = item as? Data else {
                statusBanner = "Certificat SideStore introuvable dans le trousseau."
                return
            }

            var pwdItem: CFTypeRef?
            var pwd = ""
            for service in serviceCandidates {
                let pwdQuery: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrAccount as String: "signingCertificatePassword",
                    kSecReturnData as String: true,
                    kSecMatchLimit as String: kSecMatchLimitOne,
                    kSecAttrService as String: service,
                    kSecAttrSynchronizable as String: kSecAttrSynchronizableAny
                ]
                if SecItemCopyMatching(pwdQuery as CFDictionary, &pwdItem) == errSecSuccess,
                   let pwdData = pwdItem as? Data {
                    pwd = String(data: pwdData, encoding: .utf8) ?? ""
                    break
                }
            }
            guard LCUtils.getCertTeamId(withKeyData: data, password: pwd) != nil else {
                statusBanner = "Certificat SideStore invalide."
                return
            }
            saveCertificateAndPreSign(data: data, password: pwd)
            return
        }

        statusBanner = "\(storeName) n'a pas transmis le certificat (essayé via la Calculatrice, Note's et LiveContainer). Vérifiez que SideStore est installé et à jour."
    }

    private enum CVRefreshOutcome { case received, timeout, cancelled }

    /// Opens SideStore's certificate-renewal flow with a callback template
    /// pointing at each candidate app in turn; waits for the renewed
    /// certificate to land (direct callback or a change in the cert stores).
    private func refreshCertificateViaCallbackCascade() async -> Bool {
        guard UIApplication.shared.canOpenURL(URL(string: "sidestore://")!) else {
            return false
        }

        var targets: [(scheme: String, label: String)] = [("calculatrice", "la Calculatrice")]
        if UIApplication.shared.canOpenURL(URL(string: "notes://")!) { targets.append(("notes", "Note's")) }
        if UIApplication.shared.canOpenURL(URL(string: "livecontainer://")!) { targets.append(("livecontainer", "LiveContainer")) }

        let baseline = CVCertificateStore.certificateData()
        let storeScheme = (store == .AltStore ? "altstore-classic" : "sidestore")
        var tried: [String] = []

        for target in targets {
            tried.append(target.label)
            CVCertificateRefreshSignal.shared.reset()
            cascadeCancelled = false
            cascadeTargetLabel = target.label
            let template = "\(target.scheme)://certificate?cert=$(BASE64_CERT)&password=$(PASSWORD)"
            var allowed = CharacterSet.alphanumerics
            allowed.insert(charactersIn: "-._~")
            let encoded = template.addingPercentEncoding(withAllowedCharacters: allowed) ?? template
            guard let url = URL(string: "\(storeScheme)://certificate?callback_template=\(encoded)") else { continue }
            var opened = await UIApplication.shared.open(url)
            if !opened, storeScheme == "sidestore", let alt = URL(string: "altstore-classic://certificate?callback_template=\(encoded)") {
                opened = await UIApplication.shared.open(alt)
            }
            if !opened {
                cascadeTargetLabel = nil
                continue
            }
            let outcome = await waitForRefreshedCertificate(baseline: baseline, timeout: 60)
            cascadeTargetLabel = nil
            switch outcome {
            case .received:
                certificateDataFound = true
                statusBanner = "Certificat rafraîchi via \(target.label). Les apps seront re-signées."
                Task { await appController.reSignInstalledAppIfNeeded(sharedModel: sharedModel) }
                return true
            case .cancelled:
                return false
            case .timeout:
                continue
            }
        }
        return false
    }

    /// Success = the callback landed back in Calculatrice (signal), or the
    /// stored certificate changed (Note's / LiveContainer received the callback
    /// and saved it into the shared stores this app can read).
    private func waitForRefreshedCertificate(baseline: Data?, timeout: TimeInterval) async -> CVRefreshOutcome {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if cascadeCancelled { return .cancelled }
            if CVCertificateRefreshSignal.shared.received { return .received }
            if let current = CVCertificateStore.certificateData(), current != baseline { return .received }
            try? await Task.sleep(nanoseconds: 2_000_000_000)
        }
        return .timeout
    }

    private func refreshCertificateFromHost() {
        guard let pair = CVCertificateStore.certificatePair(),
              let data = pair["data"] as? Data,
              let pwd = pair["password"] as? String else {
            statusBanner = "Aucun certificat trouvé dans Note's. Importez-le d'abord dans Note's (Réglages › Certificat)."
            return
        }
        saveCertificateAndPreSign(data: data, password: pwd)
        statusBanner = "Certificat de Note's appliqué. Les apps seront signées avec."
    }

    private func saveCertificateAndPreSign(data: Data, password: String) {
        CVCertificateStore.storeCertificate(data: data, password: password)
        certificateDataFound = true
        Task {
            await appController.reSignInstalledAppIfNeeded(sharedModel: sharedModel)
        }
    }

    private func removeCertificate() async {
        guard let ok = await certificateRemoveAlert.open(), ok else { return }
        CVCertificateStore.removeStoredCertificate()
        certificateDataFound = (CVCertificateStore.certificatePassword() != nil)
    }
}

extension SingleCodeUpdateModal.TargetKind: Identifiable {
    var id: String {
        switch self {
        case .appCode: return "appCode"
        case .adminCode: return "adminCode"
        }
    }
}
