//
//  IOS26CalculatorDecoyView.swift
//  Calculatrice
//
//  100% Authentic iOS 26 Native Calculator Decoy with Instant Zero-Menu Direct App Launch
//

import Foundation
import SwiftUI
import UIKit

struct CalcHistoryItem: Identifiable, Codable, Equatable {
    let id: UUID
    let expression: String
    let result: String
    let date: Date
}

struct IOS26CalculatorDecoyView: View {
    @EnvironmentObject private var sharedModel: SharedModel
    @EnvironmentObject private var appController: SingleHiddenAppController
    @ObservedObject private var vault = CalcVaultSecurityManager.shared
    @Environment(\.colorScheme) private var colorScheme

    // Calculator Engine State
    @State private var rawInput: String = "0"
    @State private var storedOperand: Double? = nil
    @State private var pendingOp: CalcOperator? = nil
    @State private var lastRepeatOp: CalcOperator? = nil
    @State private var lastRepeatOperand: Double? = nil
    @State private var enteringNewNumber: Bool = true
    @State private var expressionPreview: String = ""

    // Local Calculation History (Never records secret codes!)
    @State private var history: [CalcHistoryItem] = []
    @State private var showHistorySheet: Bool = false

    enum CalcOperator: String {
        case divide = "÷"
        case multiply = "×"
        case subtract = "−"
        case add = "+"

        func evaluate(_ lhs: Double, _ rhs: Double) -> Double? {
            switch self {
            case .add: return lhs + rhs
            case .subtract: return lhs - rhs
            case .multiply: return lhs * rhs
            case .divide: return rhs == 0 ? nil : lhs / rhs
            }
        }
    }

    private var isDark: Bool {
        colorScheme == .dark
    }

    private var canBackspace: Bool {
        !enteringNewNumber && rawInput != "0" && rawInput != "Erreur"
    }

    var body: some View {
        GeometryReader { geo in
            // Adaptive keypad: fits from iPhone SE (320 pt) to iPad Pro 13" in any orientation.
            let isPad = UIDevice.current.userInterfaceIdiom == .pad
            let horizontalPad: CGFloat = max(12, min(40, geo.size.width * 0.04))
            let spacing: CGFloat = max(8, min(20, geo.size.width * 0.033))
            let availableW = geo.size.width - horizontalPad * 2
            let byWidth = floor((availableW - spacing * 3) / 4)
            let reservedTop: CGFloat = 44 + 12 + max(70, geo.size.height * 0.16)
            let availableH = geo.size.height - reservedTop - 24
            let byHeight = floor((availableH - spacing * 4) / 5)
            let buttonSize = max(40, min(isPad ? 128 : 96, byWidth, byHeight))
            let wideZeroWidth = buttonSize * 2 + spacing
            let keyScale = buttonSize / 80

            ZStack {
                (isDark ? Color.black : Color(red: 0.96, green: 0.96, blue: 0.97))
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Subtle Top Bar (History button like iOS 18 / iOS 26 Calculator)
                    HStack {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            showHistorySheet = true
                        } label: {
                            Image(systemName: "list.bullet")
                                .font(.system(size: 19, weight: .medium))
                                .foregroundColor(Color(red: 1.0, green: 0.62, blue: 0.04))
                                .frame(width: 40, height: 40)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, horizontalPad + 2)
                    .padding(.top, 4)

                    Spacer(minLength: 8)

                    // Display Area (Expression + Main Result with Swipe-to-Delete)
                    VStack(alignment: .trailing, spacing: 4) {
                        if !expressionPreview.isEmpty {
                            Text(expressionPreview)
                                .font(.system(size: 24, weight: .regular, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                        }

                        Text(formattedDisplay)
                            .font(.system(size: displayFontSize(for: formattedDisplay) * max(0.7, min(1.5, keyScale)), weight: .light))
                            .foregroundColor(isDark ? .white : .black)
                            .lineLimit(1)
                            .minimumScaleFactor(0.38)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 22)
                                    .onEnded { val in
                                        if abs(val.translation.width) > abs(val.translation.height) {
                                            backspaceDigit()
                                        }
                                    }
                            )
                    }
                    .padding(.horizontal, horizontalPad + 8)
                    .padding(.bottom, 18)

                    // 4x5 Authentic iOS Circular Keypad
                    VStack(spacing: spacing) {
                        // Row 1: AC/⌫, +/-, %, ÷
                        HStack(spacing: spacing) {
                            CalcCircleKey(
                                label: canBackspace ? nil : (isAllClearState ? "AC" : "C"),
                                systemImage: canBackspace ? "delete.left" : nil,
                                diameter: buttonSize,
                                background: topFuncFill,
                                foreground: topFuncForeground,
                                fontSize: 30 * keyScale
                            ) {
                                if canBackspace {
                                    backspaceDigit()
                                } else {
                                    clearCalculator()
                                }
                            }

                            CalcCircleKey(
                                label: nil,
                                systemImage: "plus.forwardslash.minus",
                                diameter: buttonSize,
                                background: topFuncFill,
                                foreground: topFuncForeground,
                                fontSize: 30 * keyScale
                            ) {
                                toggleSign()
                            }

                            CalcCircleKey(
                                label: "%",
                                systemImage: nil,
                                diameter: buttonSize,
                                background: topFuncFill,
                                foreground: topFuncForeground,
                                fontSize: 30 * keyScale
                            ) {
                                applyPercent()
                            }

                            operatorButton(.divide, size: buttonSize)
                        }

                        // Row 2: 7, 8, 9, ×
                        HStack(spacing: spacing) {
                            digitButton("7", size: buttonSize)
                            digitButton("8", size: buttonSize)
                            digitButton("9", size: buttonSize)
                            operatorButton(.multiply, size: buttonSize)
                        }

                        // Row 3: 4, 5, 6, −
                        HStack(spacing: spacing) {
                            digitButton("4", size: buttonSize)
                            digitButton("5", size: buttonSize)
                            digitButton("6", size: buttonSize)
                            operatorButton(.subtract, size: buttonSize)
                        }

                        // Row 4: 1, 2, 3, +
                        HStack(spacing: spacing) {
                            digitButton("1", size: buttonSize)
                            digitButton("2", size: buttonSize)
                            digitButton("3", size: buttonSize)
                            operatorButton(.add, size: buttonSize)
                        }

                        // Row 5: Wide "0", ",", "="
                        HStack(spacing: spacing) {
                            CalcWideZeroKey(
                                width: wideZeroWidth,
                                height: buttonSize,
                                background: digitFill,
                                foreground: digitForeground,
                                fontSize: 34 * keyScale
                            ) {
                                tapDigit("0")
                            }

                            CalcCircleKey(
                                label: ",",
                                systemImage: nil,
                                diameter: buttonSize,
                                background: digitFill,
                                foreground: digitForeground,
                                fontSize: 34 * keyScale
                            ) {
                                tapDecimal()
                            }

                            CalcCircleKey(
                                label: "=",
                                systemImage: nil,
                                diameter: buttonSize,
                                background: appleOrange,
                                foreground: .white,
                                fontSize: 38 * keyScale
                            ) {
                                tapEquals()
                            }
                        }
                    }
                    .padding(.bottom, max(12, geo.safeAreaInsets.bottom > 0 ? 10 : 18))
                }

                // Minimalist overlay ONLY if first-time ZSign or launch is running
                if appController.isDirectLaunching {
                    ZStack {
                        Color.black.opacity(0.35).ignoresSafeArea()
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                            .scaleEffect(1.2)
                            .padding(22)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .transition(.opacity)
                }
            }
        }
        .onAppear {
            loadHistory()
            appController.attachDelegates(in: sharedModel)
        }
        .sheet(isPresented: $showHistorySheet) {
            historyDrawerSheet
        }
        .sheet(isPresented: Binding(
            get: { appController.jitAlert.show },
            set: { if !$0 { appController.jitAlert.close(result: false) } }
        )) {
            NavigationView {
                ScrollView {
                    Text(appController.jitLog.isEmpty ? "En attente d'activation JIT…" : appController.jitLog)
                        .font(.system(size: 12, design: .monospaced))
                        .padding()
                }
                .navigationTitle("JIT")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Annuler") { appController.jitAlert.close(result: false) }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Continuer") { appController.jitAlert.close(result: true) }
                    }
                }
            }
        }
        .alert("Erreur de lancement", isPresented: Binding(
            get: { appController.errorMessage != nil },
            set: { if !$0 { appController.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { appController.errorMessage = nil }
        } message: {
            Text(appController.errorMessage ?? "")
        }
    }

    // MARK: - Colors & Button Helpers

    private var appleOrange: Color {
        Color(red: 1.0, green: 0.624, blue: 0.039) // #FF9F0A
    }

    private var topFuncFill: Color {
        isDark ? Color(red: 0.647, green: 0.647, blue: 0.647) : Color(red: 0.82, green: 0.83, blue: 0.85)
    }

    private var topFuncForeground: Color {
        .black
    }

    private var digitFill: Color {
        isDark ? Color(red: 0.20, green: 0.20, blue: 0.20) : Color.white
    }

    private var digitForeground: Color {
        isDark ? .white : .black
    }

    private var isAllClearState: Bool {
        rawInput == "0" && storedOperand == nil && pendingOp == nil && expressionPreview.isEmpty
    }

    private func digitButton(_ d: String, size: CGFloat) -> some View {
        CalcCircleKey(
            label: d,
            systemImage: nil,
            diameter: size,
            background: digitFill,
            foreground: digitForeground,
            fontSize: 34 * (size / 80)
        ) {
            tapDigit(d)
        }
    }

    private func operatorButton(_ op: CalcOperator, size: CGFloat) -> some View {
        let isHighlighted = (pendingOp == op && enteringNewNumber)
        return CalcCircleKey(
            label: op.rawValue,
            systemImage: nil,
            diameter: size,
            background: isHighlighted ? .white : appleOrange,
            foreground: isHighlighted ? appleOrange : .white,
            fontSize: 38 * (size / 80)
        ) {
            tapOperator(op)
        }
    }

    // MARK: - Display Formatting

    private var formattedDisplay: String {
        if rawInput == "Erreur" { return "Erreur" }
        let isNeg = rawInput.hasPrefix("-")
        let unsigned = isNeg ? String(rawInput.dropFirst()) : rawInput
        let parts = unsigned.split(separator: ".", omittingEmptySubsequences: false)
        let intPart = String(parts.first ?? "0")

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.GroupingSeparator_Setup()

        let formattedInt: String
        if let val = Decimal(string: intPart) {
            formattedInt = formatter.string(from: val as NSDecimalNumber) ?? intPart
        } else {
            formattedInt = intPart
        }

        let prefix = isNeg ? "−" : ""
        if parts.count > 1 {
            return "\(prefix)\(formattedInt),\(parts[1])"
        }
        return "\(prefix)\(formattedInt)"
    }

    private func displayFontSize(for text: String) -> CGFloat {
        let count = text.count
        if count <= 6 { return 84 }
        if count <= 8 { return 70 }
        if count <= 10 { return 58 }
        if count <= 12 { return 48 }
        return 40
    }

    // MARK: - Calculator & Secret Dual-Code Logic

    private func tapDigit(_ digit: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if rawInput == "Erreur" {
            rawInput = digit
            enteringNewNumber = false
            return
        }
        if enteringNewNumber {
            rawInput = digit
            enteringNewNumber = false
        } else {
            let pureDigits = rawInput.filter(\.isNumber)
            guard pureDigits.count < 11 else { return }
            if rawInput == "0" {
                rawInput = digit
            } else if rawInput == "-0" {
                rawInput = "-" + digit
            } else {
                rawInput.append(digit)
            }
        }
    }

    private func tapDecimal() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if rawInput == "Erreur" || enteringNewNumber {
            rawInput = "0."
            enteringNewNumber = false
            return
        }
        if !rawInput.contains(".") {
            rawInput.append(".")
        }
    }

    private func backspaceDigit() {
        guard canBackspace else { return }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        rawInput.removeLast()
        if rawInput.isEmpty || rawInput == "-" {
            rawInput = "0"
            enteringNewNumber = true
        }
    }

    private func clearCalculator() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if !enteringNewNumber && rawInput != "0" {
            rawInput = "0"
            enteringNewNumber = true
        } else {
            rawInput = "0"
            storedOperand = nil
            pendingOp = nil
            lastRepeatOp = nil
            lastRepeatOperand = nil
            expressionPreview = ""
            enteringNewNumber = true
        }
    }

    private func toggleSign() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        guard rawInput != "Erreur" else { return }
        if rawInput.hasPrefix("-") {
            rawInput.removeFirst()
        } else if rawInput != "0" {
            rawInput = "-" + rawInput
        }
    }

    private func applyPercent() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        guard let val = Double(rawInput) else { return }
        let result: Double
        if let base = storedOperand, (pendingOp == .add || pendingOp == .subtract) {
            result = base * (val / 100.0)
        } else {
            result = val / 100.0
        }
        rawInput = cleanNumberString(result)
        enteringNewNumber = true
    }

    private func tapOperator(_ op: CalcOperator) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        guard rawInput != "Erreur", let current = Double(rawInput) else { return }

        if let existingOp = pendingOp, let lhs = storedOperand, !enteringNewNumber {
            if let computed = existingOp.evaluate(lhs, current) {
                storedOperand = computed
                rawInput = cleanNumberString(computed)
                expressionPreview = "\(formatCompact(computed)) \(op.rawValue)"
            } else {
                rawInput = "Erreur"
                storedOperand = nil
                pendingOp = nil
                expressionPreview = ""
                enteringNewNumber = true
                return
            }
        } else {
            storedOperand = current
            expressionPreview = "\(formatCompact(current)) \(op.rawValue)"
        }

        pendingOp = op
        enteringNewNumber = true
    }

    private func tapEquals() {
        // 1. Check Secret Codes FIRST when purely digits were typed with NO pending math operator!
        if pendingOp == nil && !rawInput.contains(".") && !rawInput.hasPrefix("-") {
            if vault.verifyAppCode(rawInput) {
                // Wipe display immediately so zero trace remains, then launch single hidden IPA directly!
                resetDisplaySilently()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                Task {
                    await appController.launchHiddenAppDirectly(sharedModel: sharedModel)
                }
                return
            }

            if vault.verifyAdminCode(rawInput) {
                resetDisplaySilently()
                vault.openAdminConsole()
                return
            }
        }

        // 2. Otherwise perform 100% normal Apple Calculator evaluation
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        guard rawInput != "Erreur", let current = Double(rawInput) else { return }

        if let op = pendingOp, let lhs = storedOperand {
            let exprText = "\(formatCompact(lhs)) \(op.rawValue) \(formatCompact(current))"
            guard let computed = op.evaluate(lhs, current) else {
                rawInput = "Erreur"
                storedOperand = nil
                pendingOp = nil
                expressionPreview = ""
                enteringNewNumber = true
                return
            }
            let resultStr = cleanNumberString(computed)
            expressionPreview = exprText
            rawInput = resultStr
            lastRepeatOp = op
            lastRepeatOperand = current
            storedOperand = nil
            pendingOp = nil
            enteringNewNumber = true
            appendHistory(expression: exprText, result: formattedNumber(computed))
        } else if let repOp = lastRepeatOp, let repRhs = lastRepeatOperand {
            let exprText = "\(formatCompact(current)) \(repOp.rawValue) \(formatCompact(repRhs))"
            if let computed = repOp.evaluate(current, repRhs) {
                expressionPreview = exprText
                rawInput = cleanNumberString(computed)
                enteringNewNumber = true
                appendHistory(expression: exprText, result: formattedNumber(computed))
            }
        }
    }

    private func resetDisplaySilently() {
        rawInput = "0"
        storedOperand = nil
        pendingOp = nil
        lastRepeatOp = nil
        lastRepeatOperand = nil
        expressionPreview = ""
        enteringNewNumber = true
    }

    private func cleanNumberString(_ value: Double) -> String {
        if value.isNaN || value.isInfinite { return "Erreur" }
        if value == 0 { return "0" }
        if abs(value) < 1e12 && value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(format: "%.0f", value)
        }
        var s = String(format: "%.8f", value)
        while s.contains(".") && (s.hasSuffix("0") || s.hasSuffix(".")) {
            let last = s.removeLast()
            if last == "." { break }
        }
        return s
    }

    private func formatCompact(_ value: Double) -> String {
        formattedNumber(value)
    }

    private func formattedNumber(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 8
        formatter.GroupingSeparator_Setup()
        return formatter.string(from: NSNumber(value: value)) ?? cleanNumberString(value)
    }

    // MARK: - Local History Drawer

    private var historyDrawerSheet: some View {
        NavigationView {
            Group {
                if history.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 38, weight: .light))
                            .foregroundColor(.secondary)
                        Text("Aucun historique")
                            .font(.system(size: 17, weight: .semibold))
                        Text("Vos calculs récents s'afficheront ici.")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary)
                    }
                } else {
                    List {
                        ForEach(history) { item in
                            Button {
                                rawInput = item.result
                                    .replacingOccurrences(of: " ", with: "")
                                    .replacingOccurrences(of: "\u{202F}", with: "")
                                    .replacingOccurrences(of: ",", with: ".")
                                    .replacingOccurrences(of: "−", with: "-")
                                enteringNewNumber = true
                                showHistorySheet = false
                            } label: {
                                VStack(alignment: .trailing, spacing: 3) {
                                    Text(item.expression)
                                        .font(.system(size: 14))
                                        .foregroundColor(.secondary)
                                    Text(item.result)
                                        .font(.system(size: 24, weight: .medium, design: .rounded))
                                        .foregroundColor(.primary)
                                }
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Historique")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !history.isEmpty {
                        Button("Effacer", role: .destructive) {
                            history.removeAll()
                            saveHistory()
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("OK") { showHistorySheet = false }
                        .font(.system(size: 16, weight: .semibold))
                }
            }
        }
    }

    private static let historyKey = "CalcDecoy_LocalHistory_v1"

    private func appendHistory(expression: String, result: String) {
        let item = CalcHistoryItem(id: UUID(), expression: expression, result: result, date: Date())
        history.insert(item, at: 0)
        if history.count > 40 {
            history = Array(history.prefix(40))
        }
        saveHistory()
    }

    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: Self.historyKey),
              let decoded = try? JSONDecoder().decode([CalcHistoryItem].self, from: data) else { return }
        history = decoded
    }

    private func saveHistory() {
        guard let data = try? JSONEncoder().encode(history) else { return }
        UserDefaults.standard.set(data, forKey: Self.historyKey)
    }
}

private extension NumberFormatter {
    func GroupingSeparator_Setup() {
        self.groupingSeparator = " "
        self.decimalSeparator = ","
        self.usesGroupingSeparator = true
    }
}

// MARK: - 100% Circular Calculator Key Components

private struct CalcCircleKey: View {
    let label: String?
    let systemImage: String?
    let diameter: CGFloat
    let background: Color
    let foreground: Color
    var fontSize: CGFloat = 34
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(background)
                    .frame(width: diameter, height: diameter)
                    .shadow(color: Color.black.opacity(0.08), radius: 2, x: 0, y: 1)

                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: diameter * 0.34, weight: .medium))
                        .foregroundColor(foreground)
                } else if let label {
                    Text(label.loc)
                        .font(.system(size: fontSize, weight: .regular))
                        .foregroundColor(foreground)
                }
            }
            .clipShape(Circle())
            .contentShape(Circle())
        }
        .buttonStyle(CalcKeyHighlightStyle())
    }
}

private struct CalcWideZeroKey: View {
    let width: CGFloat
    let height: CGFloat
    let background: Color
    let foreground: Color
    var fontSize: CGFloat = 34
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(background)
                    .frame(width: width, height: height)
                    .shadow(color: Color.black.opacity(0.08), radius: 2, x: 0, y: 1)

                Text("0")
                    .font(.system(size: fontSize, weight: .regular))
                    .foregroundColor(foreground)
                    .padding(.leading, height * 0.38)
            }
            .clipShape(Capsule(style: .continuous))
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(CalcKeyHighlightStyle())
    }
}

private struct CalcKeyHighlightStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.22 : 0.0)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
    }
}
