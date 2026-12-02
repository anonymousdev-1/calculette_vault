//
//  CalcInitialOnboardingView.swift
//  Calculatrice
//
//  First-Run Dual-Code Setup Wizard (Code Principal -> Direct IPA Launch | Code Admin -> Secret Console)
//

import SwiftUI
import UIKit

struct CalcInitialOnboardingView: View {
    @ObservedObject private var vault = CalcVaultSecurityManager.shared
    @Environment(\.colorScheme) private var colorScheme

    private enum WizardPhase {
        case enterAppCode
        case confirmAppCode
        case enterAdminCode
        case confirmAdminCode
    }

    @State private var phase: WizardPhase = .enterAppCode
    @State private var codeLength: Int = 4
    @State private var digits: String = ""
    @State private var draftAppCode: String = ""
    @State private var draftAdminCode: String = ""
    @State private var errorHint: String = ""
    @State private var shakeX: CGFloat = 0

    private let rows: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"]
    ]

    var body: some View {
        ZStack {
            NotesAmbientWallpaper()

            VStack(spacing: 0) {
                Spacer(minLength: 16)

                // Step Badge
                HStack(spacing: 8) {
                    stepPill(index: 1, title: "Code App", active: isAppPhase, done: !isAppPhase)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.secondary)
                    stepPill(index: 2, title: "Code Admin", active: !isAppPhase, done: false)
                }
                .padding(.bottom, 16)

                // Header
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 54, height: 54)
                        Image(systemName: isAppPhase ? "bolt.shield.fill" : "slider.horizontal.below.square.filled.and.square")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(Color(red: 1.0, green: 0.62, blue: 0.04))
                    }

                    Text(phaseTitle.loc)
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)

                    Text(errorHint.isEmpty ? phaseSubtitle : errorHint)
                        .font(.system(size: 13))
                        .foregroundColor(errorHint.isEmpty ? .secondary : .red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                // Code Length Selector on Initial Entry Steps
                if phase == .enterAppCode || phase == .enterAdminCode {
                    HStack(spacing: 8) {
                        ForEach([4, 6, 8], id: \.self) { len in
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                codeLength = len
                                digits = ""
                            } label: {
                                Text("\(len) chiffres")
                                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(codeLength == len ? Color(red: 1.0, green: 0.62, blue: 0.04) : Color.primary.opacity(0.08))
                                    )
                                    .foregroundColor(codeLength == len ? .white : .primary)
                            }
                        }
                    }
                    .padding(.top, 14)
                }

                // Dots
                HStack(spacing: 15) {
                    ForEach(0..<codeLength, id: \.self) { idx in
                        let filled = idx < digits.count
                        Circle()
                            .fill(filled ? Color(red: 1.0, green: 0.62, blue: 0.04) : Color.clear)
                            .frame(width: 13, height: 13)
                            .overlay(
                                Circle()
                                    .stroke(Color.primary.opacity(filled ? 0.0 : 0.35), lineWidth: 1.5)
                            )
                    }
                }
                .offset(x: shakeX)
                .padding(.vertical, 22)

                Spacer(minLength: 6)

                // Circular Keypad
                VStack(spacing: CalcKeypadMetrics.rowSpacing) {
                    ForEach(rows, id: \.self) { row in
                        HStack(spacing: CalcKeypadMetrics.keySpacing) {
                            ForEach(row, id: \.self) { d in
                                OnboardingRoundKey(digit: d) {
                                    appendDigit(d)
                                }
                            }
                        }
                    }

                    HStack(spacing: CalcKeypadMetrics.keySpacing) {
                        Color.clear.frame(width: CalcKeypadMetrics.keySize, height: CalcKeypadMetrics.keySize)

                        OnboardingRoundKey(digit: "0") {
                            appendDigit("0")
                        }

                        if !digits.isEmpty {
                            Button {
                                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                                digits.removeLast()
                            } label: {
                                Image(systemName: "delete.left.fill")
                                    .font(.system(size: 22, weight: .medium))
                                    .foregroundColor(.primary)
                                    .frame(width: CalcKeypadMetrics.keySize, height: CalcKeypadMetrics.keySize)
                                    .background(Color.primary.opacity(0.06), in: Circle())
                                    .clipShape(Circle())
                            }
                        } else {
                            Color.clear.frame(width: CalcKeypadMetrics.keySize, height: CalcKeypadMetrics.keySize)
                        }
                    }
                }
                .padding(.bottom, 26)
            }
        }
    }

    private var isAppPhase: Bool {
        phase == .enterAppCode || phase == .confirmAppCode
    }

    private var phaseTitle: String {
        switch phase {
        case .enterAppCode: return "1. Choisissez le Code App"
        case .confirmAppCode: return "Confirmez le Code App"
        case .enterAdminCode: return "2. Choisissez le Code Admin"
        case .confirmAdminCode: return "Confirmez le Code Admin"
        }
    }

    private var phaseSubtitle: String {
        switch phase {
        case .enterAppCode:
            return "Sur la Calculatrice, taper ce code puis « = » ouvrira directement votre application masquée sans aucun menu."
        case .confirmAppCode:
            return "Saisissez une seconde fois votre Code App."
        case .enterAdminCode:
            return "Ce 2e code suivi de « = » ouvrira le panneau caché pour importer ou remplacer votre .ipa et votre certificat."
        case .confirmAdminCode:
            return "Saisissez une seconde fois votre Code Admin."
        }
    }

    private func stepPill(index: Int, title: String, active: Bool, done: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: done ? "checkmark.circle.fill" : "\(index).circle.fill")
                .font(.system(size: 13, weight: .bold))
            Text(title.loc)
                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
        }
        .foregroundColor(active ? .white : (done ? .green : .secondary))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(active ? Color(red: 1.0, green: 0.62, blue: 0.04) : Color.primary.opacity(0.07))
        )
    }

    private func appendDigit(_ d: String) {
        guard digits.count < codeLength else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        errorHint = ""
        digits.append(d)
        if digits.count == codeLength {
            let entry = digits
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                advance(with: entry)
            }
        }
    }

    private func triggerShake(_ message: String) {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        errorHint = message
        digits = ""
        withAnimation(.linear(duration: 0.06)) { shakeX = -12 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            withAnimation(.linear(duration: 0.06)) { shakeX = 12 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) { shakeX = 0 }
        }
    }

    private func advance(with entry: String) {
        switch phase {
        case .enterAppCode:
            draftAppCode = entry
            digits = ""
            withAnimation { phase = .confirmAppCode }

        case .confirmAppCode:
            if entry == draftAppCode {
                digits = ""
                codeLength = 4
                withAnimation { phase = .enterAdminCode }
            } else {
                phase = .enterAppCode
                triggerShake("Les deux codes ne correspondent pas.")
            }

        case .enterAdminCode:
            if entry == draftAppCode {
                triggerShake("Le Code Admin doit être différent du Code App.")
                return
            }
            draftAdminCode = entry
            digits = ""
            withAnimation { phase = .confirmAdminCode }

        case .confirmAdminCode:
            if entry == draftAdminCode {
                _ = vault.completeInitialSetup(appCode: draftAppCode, adminCode: draftAdminCode)
            } else {
                phase = .enterAdminCode
                triggerShake("Les deux codes Admin ne correspondent pas.")
            }
        }
    }
}

// MARK: - Single Code Update Modal (Used Inside Admin Console)

struct SingleCodeUpdateModal: View {
    enum TargetKind {
        case appCode
        case adminCode
    }

    let kind: TargetKind
    let onCompleted: () -> Void
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var vault = CalcVaultSecurityManager.shared

    @State private var codeLength: Int = 4
    @State private var digits: String = ""
    @State private var firstDraft: String = ""
    @State private var isConfirming: Bool = false
    @State private var errorHint: String = ""

    private let rows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]

    var body: some View {
        NavigationView {
            ZStack {
                NotesAmbientWallpaper()

                VStack(spacing: 16) {
                    Spacer(minLength: 8)

                    Text(isConfirming
                         ? "Confirmez le nouveau code"
                         : (kind == .appCode ? "Nouveau Code App" : "Nouveau Code Admin"))
                        .font(.system(size: 21, weight: .bold, design: .rounded))

                    Text(errorHint.isEmpty
                         ? (kind == .appCode
                            ? "Taper ce code puis « = » lance directement l'application masquée."
                            : "Taper ce code puis « = » ouvre le panneau d'administration.")
                         : errorHint)
                        .font(.system(size: 13))
                        .foregroundColor(errorHint.isEmpty ? .secondary : .red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    if !isConfirming {
                        HStack(spacing: 8) {
                            ForEach([4, 6, 8], id: \.self) { len in
                                Button {
                                    codeLength = len
                                    digits = ""
                                } label: {
                                    Text("\(len) chiffres")
                                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(
                                            Capsule().fill(codeLength == len ? Color.orange : Color.primary.opacity(0.08))
                                        )
                                        .foregroundColor(codeLength == len ? .white : .primary)
                                }
                            }
                        }
                    }

                    HStack(spacing: 14) {
                        ForEach(0..<codeLength, id: \.self) { idx in
                            Circle()
                                .fill(idx < digits.count ? Color.orange : Color.clear)
                                .frame(width: 13, height: 13)
                                .overlay(Circle().stroke(Color.primary.opacity(0.35), lineWidth: 1.5))
                        }
                    }
                    .padding(.vertical, 12)

                    VStack(spacing: CalcKeypadMetrics.rowSpacing) {
                        ForEach(rows, id: \.self) { row in
                            HStack(spacing: CalcKeypadMetrics.keySpacing) {
                                ForEach(row, id: \.self) { d in
                                    OnboardingRoundKey(digit: d) { tap(d) }
                                }
                            }
                        }
                        HStack(spacing: CalcKeypadMetrics.keySpacing) {
                            Color.clear.frame(width: CalcKeypadMetrics.keySize, height: CalcKeypadMetrics.keySize)
                            OnboardingRoundKey(digit: "0") { tap("0") }
                            if !digits.isEmpty {
                                Button {
                                    digits.removeLast()
                                } label: {
                                    Image(systemName: "delete.left.fill")
                                        .font(.system(size: 22))
                                        .foregroundColor(.primary)
                                        .frame(width: CalcKeypadMetrics.keySize, height: CalcKeypadMetrics.keySize)
                                        .background(Color.primary.opacity(0.06), in: Circle())
                                }
                            } else {
                                Color.clear.frame(width: CalcKeypadMetrics.keySize, height: CalcKeypadMetrics.keySize)
                            }
                        }
                    }

                    Spacer()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Annuler") { dismiss() }
                }
            }
        }
    }

    private func tap(_ d: String) {
        guard digits.count < codeLength else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        errorHint = ""
        digits.append(d)
        if digits.count == codeLength {
            let submitted = digits
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                handleComplete(submitted)
            }
        }
    }

    private func handleComplete(_ code: String) {
        if !isConfirming {
            if kind == .appCode && vault.verifyAdminCode(code) {
                errorHint = "Doit être différent du Code Admin."
                digits = ""
                return
            }
            if kind == .adminCode && vault.verifyAppCode(code) {
                errorHint = "Doit être différent du Code App."
                digits = ""
                return
            }
            firstDraft = code
            digits = ""
            isConfirming = true
        } else {
            guard code == firstDraft else {
                errorHint = "Les deux saisies ne correspondent pas."
                digits = ""
                isConfirming = false
                return
            }
            let ok = (kind == .appCode) ? vault.updateAppCode(code) : vault.updateAdminCode(code)
            if ok {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                onCompleted()
                dismiss()
            } else {
                errorHint = "Impossible d'enregistrer ce code."
                digits = ""
                isConfirming = false
            }
        }
    }
}

private struct OnboardingRoundKey: View {
    let digit: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(digit)
                .font(.system(size: CalcKeypadMetrics.keySize * 0.42, weight: .regular, design: .rounded))
                .foregroundColor(.primary)
                .frame(width: CalcKeypadMetrics.keySize, height: CalcKeypadMetrics.keySize)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(Color.primary.opacity(0.12), lineWidth: 0.7))
                .clipShape(Circle())
                .contentShape(Circle())
        }
    }
}

/// Adaptive key metrics for the passcode keypads (iPhone SE → iPad Pro 13").
enum CalcKeypadMetrics {
    static var keySize: CGFloat {
        let b = UIScreen.main.bounds
        let short = min(b.width, b.height)
        let long = max(b.width, b.height)
        let cap: CGFloat = UIDevice.current.userInterfaceIdiom == .pad ? 96 : 84
        return max(54, min(cap, short * 0.2, long * 0.105))
    }
    static var keySpacing: CGFloat { keySize * 0.32 }
    static var rowSpacing: CGFloat { keySize * 0.19 }
}
