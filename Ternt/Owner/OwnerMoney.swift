import SwiftUI
import UIKit

enum OwnerMoneyPane: String, CaseIterable, Identifiable {
    case transactions = "Transactions"
    case statements = "Statements"
    case add = "Add money"
    var id: String { rawValue }
}

enum OwnerMoveKind: String {
    case payout, rent, fee, repair, added
}

enum OwnerMoveStatus: String {
    case completed = "Completed"
    case rejected = "Rejected · bank details didn't match"
    case received = "Received"
    case deducted = "Deducted"
    case paid = "Paid"
}

struct OwnerMove: Identifiable, Equatable {
    var id: String
    var title: String
    var detail: String
    var amount: Int
    var balance: Int
    var day: String
    var kind: OwnerMoveKind
    var status: OwnerMoveStatus
    var unit: String
    var tag: String
}

struct OwnerStatement: Identifiable {
    var id: String
    var title: String
    var range: String
    var published: String
    var fresh: Bool
    var lines: [(String, Int)]
    var closing: Int
    var reserve: Int
    var net: Int
}

struct OwnerBank: Equatable {
    var holder = "R. Krishnan"
    var bank = "HDFC Bank"
    var tail = "2291"
    var verified = true
    var lastPayout = "10 Nov"
}

@Observable
final class OwnerLedger {
    var property = "All properties"
    var pane: OwnerMoneyPane = .transactions
    var bank = OwnerBank()
    var approval = true
    var additions: [OwnerMove] = []

    let properties = ["All properties", "Bay Breeze · A-203", "Bay Breeze · A-101"]

    let moves: [OwnerMove] = [
        OwnerMove(id: "pay-10", title: "Paid to your bank", detail: "10 Nov · Bank transfer", amount: -49950, balance: 12150, day: "10 Nov", kind: .payout, status: .completed, unit: "", tag: "Payout"),
        OwnerMove(id: "pay-6", title: "Paid to your bank", detail: "6 Nov · Bank transfer", amount: 49950, balance: 62100, day: "6 Nov", kind: .payout, status: .rejected, unit: "", tag: "Payout"),
        OwnerMove(id: "rent-203", title: "Rent · A-203", detail: "5 Nov · Arjun Mehta · UPI", amount: 30000, balance: 62100, day: "5 Nov", kind: .rent, status: .received, unit: "Bay Breeze · A-203", tag: "Rent"),
        OwnerMove(id: "fee-nov", title: "Management fee", detail: "4 Nov · November 2026", amount: -3850, balance: 32100, day: "4 Nov", kind: .fee, status: .deducted, unit: "", tag: "Fee"),
        OwnerMove(id: "rent-101", title: "Rent · A-101", detail: "3 Nov · Priya Raman · UPI", amount: 25000, balance: 35950, day: "3 Nov", kind: .rent, status: .received, unit: "Bay Breeze · A-101", tag: "Rent"),
        OwnerMove(id: "tap", title: "Tap repair · A-101", detail: "2 Nov · Imran · you approved 1 Nov", amount: -1200, balance: 10950, day: "2 Nov", kind: .repair, status: .paid, unit: "Bay Breeze · A-101", tag: "Repair")
    ]

    let statements: [OwnerStatement] = [
        OwnerStatement(id: "oct", title: "October 2026 statement", range: "1–31 Oct · published 11 Nov", published: "Published 11 Nov", fresh: true, lines: [("Opening balance", 10000), ("Rent received", 55000), ("Repairs", 0), ("Management fee", -3850), ("Paid to you", -49000)], closing: 12150, reserve: -10000, net: 2150),
        OwnerStatement(id: "sep", title: "September 2026", range: "Published 10 Oct", published: "Published 10 Oct", fresh: false, lines: [], closing: 10000, reserve: 0, net: 10000),
        OwnerStatement(id: "aug", title: "August 2026", range: "Published 11 Sep", published: "Published 11 Sep", fresh: false, lines: [], closing: 0, reserve: 0, net: 0),
        OwnerStatement(id: "jul", title: "July 2026", range: "Published 9 Aug", published: "Published 9 Aug", fresh: false, lines: [], closing: 0, reserve: 0, net: 0),
        OwnerStatement(id: "jun", title: "June 2026", range: "Published 10 Jul", published: "Published 10 Jul", fresh: false, lines: [], closing: 0, reserve: 0, net: 0)
    ]

    var shownMoves: [OwnerMove] {
        let all = additions + moves
        guard property != "All properties" else { return all }
        return all.filter { $0.unit == property || $0.unit.isEmpty && $0.kind == .payout }
    }

    var cashIn: Int { shownMoves.filter { $0.kind == .rent && $0.amount > 0 }.reduce(0) { $0 + $1.amount } }
    var cashOut: Int { shownMoves.filter { $0.kind == .fee || $0.kind == .repair }.reduce(0) { $0 + abs($1.amount) } }
    var paidOut: Int { shownMoves.filter { $0.kind == .payout && $0.status == .completed }.reduce(0) { $0 + abs($1.amount) } }
    var added: Int { additions.reduce(0) { $0 + $1.amount } }

    func record(unit: String, amount: Int, reason: String) {
        additions.insert(OwnerMove(id: UUID().uuidString, title: "\(reason) · \(unit)", detail: "You added · \(reason)", amount: amount, balance: 12150 + added + amount, day: "Today", kind: .added, status: .received, unit: unit, tag: reason), at: 0)
    }
}

struct OwnerFinancePage: View {
    @Environment(OwnerLedger.self) private var ledger
    @Environment(\.palette) private var palette
    @State private var filter = "All"
    @State private var bank = false
    @State private var share: ShareFile?
    @State private var ask = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    summaryRow
                    bankCard
                    panePicker
                    switch ledger.pane {
                    case .transactions: transactionList
                    case .statements: statementList
                    case .add: AddMoneyFlow()
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .pageSky()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { propertyMenu }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(["All", "Money in", "Money out", "Payouts"], id: \.self) { name in
                            Button(name) { filter = name }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(filter)
                                .font(.system(size: 15, weight: .semibold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .foregroundStyle(palette.ink)
                    }
                    .accessibilityLabel("Filter")
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
            .sheet(isPresented: $bank) { BankEditor() }
            .sheet(item: $share) { file in
                ActivitySheet(url: file.url)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var summaryRow: some View {
        HStack(spacing: 8) {
            metric("Cash in", ledger.cashIn, OwnerMoneyInk.gain)
            metric("Cash out", ledger.cashOut, OwnerMoneyInk.loss)
            metric("Paid to you", ledger.paidOut, palette.ink)
        }
    }

    private func metric(_ title: String, _ amount: Int, _ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(palette.secondary)
            Text(OwnerMoneyInk.rupee(amount))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var bankCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "building.columns")
                .font(.body.weight(.semibold))
                .foregroundStyle(palette.ink)
                .frame(width: 36, height: 36)
                .background(palette.fill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Rent is paid to")
                    .font(.caption)
                    .foregroundStyle(palette.secondary)
                Text("\(ledger.bank.bank) · ••\(ledger.bank.tail)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.ink)
                Text(ledger.bank.verified ? "Verified · last payout \(ledger.bank.lastPayout)" : "Not verified yet")
                    .font(.caption)
                    .foregroundStyle(OwnerMoneyInk.gain)
            }
            Spacer(minLength: 8)
            Button("Update") { bank = true }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(palette.fill, in: Capsule())
        }
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var panePicker: some View {
        HStack(spacing: 6) {
            ForEach(OwnerMoneyPane.allCases) { pane in
                Button {
                    ledger.pane = pane
                } label: {
                    Text(pane.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(ledger.pane == pane ? palette.onInverse : palette.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(ledger.pane == pane ? palette.inverse : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(palette.surface, in: Capsule())
    }

    private var propertyMenu: some View {
        Menu {
            ForEach(ledger.properties, id: \.self) { name in
                Button(name) { ledger.property = name }
            }
        } label: {
            HStack(spacing: 4) {
                Text(ledger.property)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(palette.ink)
        }
    }

    private var transactionList: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 0) {
                ForEach(filtered) { move in
                    MoveRow(move: move)
                    if move.id != filtered.last?.id {
                        Rectangle().fill(palette.line).frame(height: 1).padding(.leading, 56)
                    }
                }
                HStack {
                    Text("Opening balance 1 Nov")
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                    Spacer()
                    Text(OwnerMoneyInk.rupee(12150))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.ink)
                }
                .padding(14)
            }
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private var filtered: [OwnerMove] {
        ledger.shownMoves.filter { move in
            switch filter {
            case "Money in": return move.amount > 0 && move.kind != .payout
            case "Money out": return move.amount < 0 && move.kind != .payout
            case "Payouts": return move.kind == .payout
            default: return true
            }
        }
    }

    private var statementList: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let current = ledger.statements.first {
                StatementCard(statement: current, download: {
                    share = ShareFile(url: OwnerPaper.pdf(current, bank: ledger.bank))
                }, transactions: {
                    ledger.pane = .transactions
                })
            }
            Text("Earlier statements")
                .font(.headline)
                .foregroundStyle(palette.ink)
            VStack(spacing: 0) {
                ForEach(ledger.statements.dropFirst()) { statement in
                    HStack(spacing: 12) {
                        Image(systemName: "doc")
                            .foregroundStyle(palette.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(statement.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.ink)
                            Text(statement.published)
                                .font(.caption)
                                .foregroundStyle(palette.secondary)
                        }
                        Spacer()
                        Button {
                            share = ShareFile(url: OwnerPaper.pdf(statement, bank: ledger.bank))
                        } label: {
                            Image(systemName: "square.and.arrow.down")
                                .foregroundStyle(palette.ink)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(14)
                    if statement.id != ledger.statements.last?.id {
                        Rectangle().fill(palette.line).frame(height: 1).padding(.leading, 44)
                    }
                }
            }
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }
}

private struct MoveRow: View {
    var move: OwnerMove
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.16), in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(move.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.ink)
                Text(move.detail)
                    .font(.caption)
                    .foregroundStyle(palette.secondary)
                status
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(OwnerMoneyInk.signed(move.amount))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(move.amount < 0 ? OwnerMoneyInk.loss : OwnerMoneyInk.gain)
                Text("Bal \(OwnerMoneyInk.rupee(move.balance))")
                    .font(.caption2)
                    .foregroundStyle(palette.tertiary)
                Text(move.tag)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.secondary)
            }
        }
        .padding(14)
    }

    private var symbol: String {
        switch move.kind {
        case .payout: return move.status == .rejected ? "xmark" : "arrow.right"
        case .rent, .added: return "arrow.down"
        case .fee, .repair: return "arrow.up"
        }
    }

    private var tint: Color {
        move.status == .rejected ? OwnerMoneyInk.loss : (move.amount < 0 ? OwnerMoneyInk.loss : OwnerMoneyInk.gain)
    }

    private var status: some View {
        HStack(spacing: 4) {
            Image(systemName: move.status == .rejected ? "xmark" : "checkmark")
                .font(.caption2.weight(.bold))
            Text(move.status.rawValue)
                .font(.caption2.weight(.semibold))
        }
        .foregroundStyle(move.status == .rejected ? OwnerMoneyInk.loss : OwnerMoneyInk.gain)
    }
}

private struct StatementCard: View {
    var statement: OwnerStatement
    var download: () -> Void
    var transactions: () -> Void
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(statement.title)
                    .font(.headline)
                    .foregroundStyle(palette.ink)
                if statement.fresh {
                    Text("NEW")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(OwnerMoneyInk.gain)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(OwnerMoneyInk.gain.opacity(0.16), in: Capsule())
                }
                Spacer()
            }
            ForEach(Array(statement.lines.enumerated()), id: \.offset) { _, line in
                HStack {
                    Text(line.0)
                        .foregroundStyle(palette.secondary)
                    Spacer()
                    Text(line.1 == 0 ? "₹0" : OwnerMoneyInk.signed(line.1))
                        .foregroundStyle(line.1 < 0 ? OwnerMoneyInk.loss : (line.1 > 0 && line.0 != "Opening balance" ? OwnerMoneyInk.gain : palette.ink))
                }
                .font(.subheadline)
            }
            rule
            labeled("Closing balance", OwnerMoneyInk.rupee(statement.closing), palette.ink)
            labeled("Property reserve held", OwnerMoneyInk.signed(statement.reserve), palette.secondary)
            labeled("Net owner funds", OwnerMoneyInk.rupee(statement.net), palette.ink)
                .fontWeight(.semibold)
            HStack(spacing: 8) {
                Button(action: download) {
                    Text("Download PDF")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(red: 0.07, green: 0.16, blue: 0.12))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(OwnerMoneyInk.button, in: Capsule())
                }
                .buttonStyle(.plain)
                Button(action: transactions) {
                    Text("See transactions")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(palette.fill, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var rule: some View {
        Rectangle().fill(palette.line).frame(height: 1)
    }

    private func labeled(_ title: String, _ value: String, _ ink: Color) -> some View {
        HStack {
            Text(title).foregroundStyle(palette.ink)
            Spacer()
            Text(value).foregroundStyle(ink)
        }
        .font(.subheadline)
    }
}

private struct AddMoneyFlow: View {
    @Environment(OwnerLedger.self) private var ledger
    @Environment(\.palette) private var palette
    @State private var step = 1
    @State private var unit = "Bay Breeze · A-203"
    @State private var amount = "2400"
    @State private var reason = "Repairs"
    @State private var method = "UPI"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            stepHead
            if step == 1 { details } else if step == 2 { pay } else { done }
        }
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var stepHead: some View {
        HStack(spacing: 8) {
            stepPill(1, "Details")
            Rectangle().fill(palette.line).frame(height: 1)
            stepPill(2, "Pay")
            Rectangle().fill(palette.line).frame(height: 1)
            stepPill(3, "Done")
        }
    }

    private func stepPill(_ number: Int, _ title: String) -> some View {
        HStack(spacing: 6) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundStyle(step == number ? Color(red: 0.07, green: 0.16, blue: 0.12) : palette.secondary)
                .frame(width: 22, height: 22)
                .background(step == number ? OwnerMoneyInk.button : palette.fill, in: Circle())
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(step == number ? palette.ink : palette.tertiary)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Send money to your property manager for repairs, renovation or the reserve. It shows on your next statement.")
                .font(.subheadline)
                .foregroundStyle(palette.secondary)
            Text("Property")
                .font(.caption)
                .foregroundStyle(palette.secondary)
            Menu {
                ForEach(ledger.properties.filter { $0 != "All properties" }, id: \.self) { name in
                    Button(name) { unit = name }
                }
            } label: {
                HStack {
                    Text(unit).foregroundStyle(palette.ink)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(palette.tertiary)
                }
                .padding(14)
                .background(palette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            Text("Amount")
                .font(.caption)
                .foregroundStyle(palette.secondary)
            HStack {
                Text("₹").foregroundStyle(palette.secondary)
                TextField("0", text: $amount)
                    .keyboardType(.numberPad)
                    .foregroundStyle(palette.ink)
            }
            .padding(14)
            .background(palette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            Text("For")
                .font(.caption)
                .foregroundStyle(palette.secondary)
            HStack(spacing: 8) {
                ForEach(["Repairs", "Renovation", "Reserve"], id: \.self) { name in
                    Button(name) { reason = name }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(reason == name ? Color(red: 0.07, green: 0.16, blue: 0.12) : palette.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(reason == name ? OwnerMoneyInk.button : palette.fill, in: Capsule())
                        .buttonStyle(.plain)
                }
            }
            Text("Pay with")
                .font(.caption)
                .foregroundStyle(palette.secondary)
            HStack(spacing: 8) {
                ForEach(["UPI", "Bank transfer"], id: \.self) { name in
                    Button(name) { method = name }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(method == name ? palette.onInverse : palette.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(method == name ? palette.inverse : palette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .buttonStyle(.plain)
                }
            }
            go("Continue") { step = 2 }
                .disabled((Int(amount.filter(\.isNumber)) ?? 0) <= 0)
        }
    }

    private var pay: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(method) of \(OwnerMoneyInk.rupee(Int(amount.filter(\.isNumber)) ?? 0)) for \(reason.lowercased()) at \(unit).")
                .font(.subheadline)
                .foregroundStyle(palette.secondary)
            Text("This stays on your next statement. Nothing is sent to a bank from this screen.")
                .font(.caption)
                .foregroundStyle(palette.tertiary)
            go("Confirm") {
                let value = Int(amount.filter(\.isNumber)) ?? 0
                ledger.record(unit: unit, amount: value, reason: reason)
                step = 3
            }
        }
    }

    private var done: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Added")
                .font(.headline)
                .foregroundStyle(palette.ink)
            Text("\(OwnerMoneyInk.rupee(Int(amount.filter(\.isNumber)) ?? 0)) for \(reason.lowercased()) is on your money list.")
                .font(.subheadline)
                .foregroundStyle(palette.secondary)
            go("See transactions") { ledger.pane = .transactions }
        }
    }

    private func go(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color(red: 0.07, green: 0.16, blue: 0.12))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(OwnerMoneyInk.button, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct BankEditor: View {
    @Environment(OwnerLedger.self) private var ledger
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var holder = ""
    @State private var account = ""
    @State private var again = ""
    @State private var code = ""
    @State private var sms = ""
    @State private var checking = false
    @State private var notice = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Your property manager pays your rent here every month. The name must match your bank account.")
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                    field("Account holder name", text: $holder, hint: "Name on the account")
                    field("Account number", text: $account, hint: "Enter account number")
                    field("Re-enter account number", text: $again, hint: "Enter it again")
                    field("IFSC code", text: $code, hint: "E.G. HDFC0001234")
                    Text("We'll fill in the bank and branch from this code.")
                        .font(.caption)
                        .foregroundStyle(palette.tertiary)
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "lock")
                        Text("We'll send a code to your phone to confirm this change, and tell your property manager. Your next payout goes to the new account once it's verified.")
                    }
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
                    .padding(12)
                    .background(palette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    if checking {
                        field("Code", text: $sms, hint: "6 digit code")
                    }
                    if !notice.isEmpty {
                        Text(notice)
                            .font(.subheadline)
                            .foregroundStyle(OwnerMoneyInk.loss)
                    }
                    Button(checking ? "Confirm code" : "Verify and save") { save() }
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color(red: 0.07, green: 0.16, blue: 0.12))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(OwnerMoneyInk.button, in: Capsule())
                        .buttonStyle(.plain)
                }
                .padding(22)
            }
            .background(palette.canvas)
            .navigationTitle("Bank details for payouts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .toolbarBackground(palette.canvas, for: .navigationBar)
        }
        .presentationDetents([.large])
        .presentationBackground(palette.canvas)
        .presentationDragIndicator(.visible)
        .onAppear { holder = ledger.bank.holder }
    }

    private func field(_ title: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.ink)
            TextField(hint, text: text)
                .textInputAutocapitalization(title == "IFSC code" ? .characters : .words)
                .keyboardType(title.contains("Account") || title == "Code" ? .numberPad : .default)
                .padding(14)
                .background(palette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(palette.ink)
        }
    }

    private func save() {
        notice = ""
        let digits = account.filter(\.isNumber)
        guard holder.trimmingCharacters(in: .whitespaces).count > 1 else { notice = "Enter the account holder name."; return }
        guard digits.count >= 8, digits == again.filter(\.isNumber) else { notice = "The account numbers need to match."; return }
        guard code.trimmingCharacters(in: .whitespaces).count >= 11 else { notice = "Enter the IFSC code."; return }
        if !checking {
            checking = true
            return
        }
        guard sms.filter(\.isNumber).count == 6 else { notice = "Enter the 6 digit code."; return }
        ledger.bank.holder = holder.trimmingCharacters(in: .whitespaces)
        ledger.bank.tail = String(digits.suffix(4))
        ledger.bank.bank = code.uppercased().hasPrefix("HDFC") ? "HDFC Bank" : "Bank · \(code.prefix(4))"
        ledger.bank.verified = true
        dismiss()
    }
}

struct OwnerMoneyDash: View {
    var openFinance: () -> Void
    @Environment(OwnerLedger.self) private var ledger
    @Environment(\.palette) private var palette
    @State private var ask = false
    @State private var note = ""
    @State private var sent = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                dashCard("Cash in", OwnerMoneyInk.rupee(ledger.cashIn), "Rent from 2 units", OwnerMoneyInk.gain)
                dashCard("Cash out", OwnerMoneyInk.rupee(ledger.cashOut), "Fees and repairs", OwnerMoneyInk.loss)
                dashCard("Paid to you", OwnerMoneyInk.rupee(ledger.paidOut), "Sent on \(ledger.bank.lastPayout)", palette.ink)
                VStack(alignment: .leading, spacing: 4) {
                    Text("You added")
                        .font(.caption)
                        .foregroundStyle(palette.secondary)
                    Text(OwnerMoneyInk.rupee(ledger.added))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(palette.ink)
                    Button("Add money") {
                        ledger.pane = .add
                        openFinance()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(OwnerMoneyInk.gain)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            if ledger.approval { approval }
            HStack(alignment: .top, spacing: 8) {
                gauge("Rent collected", 1, OwnerMoneyInk.gain, "₹55,000 of ₹55,000", "as of 18 Nov")
                gauge("Occupied", 1, Color(red: 0.45, green: 0.62, blue: 0.98), "2 of 2 units let", "A-101, A-203")
            }
            if let statement = ledger.statements.first {
                statementCard(statement)
            }
            recent
            manager
        }
        .padding(.horizontal, 22)
        .sheet(isPresented: $ask) { question }
    }

    private func dashCard(_ title: String, _ amount: String, _ note: String, _ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(palette.secondary)
            Text(amount)
                .font(.title3.weight(.semibold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(note)
                .font(.caption)
                .foregroundStyle(palette.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var approval: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Needs your approval")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.ink)
                Spacer()
                Text("1")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(palette.onInverse)
                    .frame(width: 22, height: 22)
                    .background(OwnerMoneyInk.loss, in: Circle())
            }
            Text("Repair estimate · A-203")
                .font(.caption)
                .foregroundStyle(palette.secondary)
            Text("Raised 24 Nov")
                .font(.caption)
                .foregroundStyle(palette.tertiary)
            Text("Leak under the kitchen sink")
                .font(.headline)
                .foregroundStyle(palette.ink)
            Text("Ravi · estimate ₹2,400")
                .font(.subheadline)
                .foregroundStyle(palette.secondary)
            HStack(spacing: 8) {
                Button("Approve") { ledger.approval = false }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(OwnerMoneyInk.loss, in: Capsule())
                    .buttonStyle(.plain)
                Button("Ask a question") { ask = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(palette.fill, in: Capsule())
                    .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func gauge(_ title: String, _ progress: Double, _ tint: Color, _ detail: String, _ note: String) -> some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(tint.opacity(0.22), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int((progress * 100).rounded()))%")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(palette.ink)
            }
            .frame(width: 92, height: 92)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.ink)
            Text(detail)
                .font(.caption)
                .foregroundStyle(palette.secondary)
                .multilineTextAlignment(.center)
            Text(note)
                .font(.caption2)
                .foregroundStyle(palette.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func statementCard(_ statement: OwnerStatement) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Latest owner statement")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.ink)
                if statement.fresh {
                    Text("NEW")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(OwnerMoneyInk.gain)
                }
                Spacer()
            }
            Text("October 2026")
                .font(.headline)
                .foregroundStyle(palette.ink)
            Text(statement.range)
                .font(.caption)
                .foregroundStyle(palette.secondary)
            HStack {
                mini("Rent in", "₹55,000")
                mini("Fees out", "₹3,850")
                mini("Reserve", "₹10,000")
            }
            Button("All statements") {
                ledger.pane = .statements
                openFinance()
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(OwnerMoneyInk.gain)
        }
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func mini(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(palette.tertiary)
            Text(value).font(.subheadline.weight(.semibold)).foregroundStyle(palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Recent money")
                    .font(.headline)
                    .foregroundStyle(palette.ink)
                Spacer()
                Button("See all in Finance") {
                    ledger.pane = .transactions
                    openFinance()
                }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(OwnerMoneyInk.gain)
            }
            VStack(spacing: 0) {
                ForEach(ledger.shownMoves.prefix(5)) { move in
                    MoveRow(move: move)
                }
            }
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private var manager: some View {
        HStack(spacing: 12) {
            Text("PM")
                .font(.caption.weight(.bold))
                .foregroundStyle(palette.ink)
                .frame(width: 36, height: 36)
                .background(palette.fill, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("Your property manager")
                    .font(.caption)
                    .foregroundStyle(palette.secondary)
                Text("Manager")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.ink)
            }
            Spacer()
            Button { ask = true } label: {
                Image(systemName: "phone")
                    .foregroundStyle(palette.ink)
                    .frame(width: 36, height: 36)
                    .background(palette.fill, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Message your manager")
            Button { ask = true } label: {
                Image(systemName: "bubble.left")
                    .foregroundStyle(palette.ink)
                    .frame(width: 36, height: 36)
                    .background(palette.fill, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ask your manager")
        }
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var question: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text(sent ? "Sent to your property manager." : "Ask about the leak under the kitchen sink.")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
                if !sent {
                    TextField("Your question", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(14)
                        .background(palette.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                Spacer()
            }
            .padding(22)
            .background(palette.canvas)
            .navigationTitle("Ask a question")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { ask = false }
                }
                if !sent {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Send") { sent = true }
                            .disabled(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(palette.canvas)
    }
}

func grouped(_ amount: Int) -> String {
    let format = NumberFormatter()
    format.numberStyle = .decimal
    return format.string(from: NSNumber(value: amount)) ?? "\(amount)"
}

enum OwnerMoneyInk {
    static let gain = Color(red: 0.40, green: 0.86, blue: 0.58)
    static let loss = Color(red: 0.95, green: 0.45, blue: 0.62)
    static let button = Color(red: 0.49, green: 0.91, blue: 0.67)

    static func rupee(_ amount: Int) -> String { "₹\(grouped(abs(amount)))" }
    static func signed(_ amount: Int) -> String {
        if amount == 0 { return "₹0" }
        return amount < 0 ? "−₹\(grouped(abs(amount)))" : "+₹\(grouped(amount))"
    }
}

struct ActivitySheet: UIViewControllerRepresentable {
    var url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct ShareFile: Identifiable {
    var id: String { url.path }
    var url: URL
}

enum OwnerPaper {
    static func pdf(_ statement: OwnerStatement, bank: OwnerBank) -> URL {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 612, height: 792))
        let data = renderer.pdfData { context in
            context.beginPage()
            let title = statement.title as NSString
            title.draw(at: CGPoint(x: 48, y: 48), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 22)])
            var y: CGFloat = 88
            let lines = statement.lines.isEmpty
                ? [("Published", 0)]
                : statement.lines
            for line in lines {
                let label = line.0 as NSString
                label.draw(at: CGPoint(x: 48, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 14)])
                let value = (line.0 == "Published" ? statement.published : OwnerMoneyInk.signed(line.1)) as NSString
                value.draw(at: CGPoint(x: 360, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 14)])
                y += 28
            }
            if !statement.lines.isEmpty {
                ("Closing balance  \(OwnerMoneyInk.rupee(statement.closing))" as NSString).draw(at: CGPoint(x: 48, y: y + 12), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 16)])
                ("Net owner funds  \(OwnerMoneyInk.rupee(statement.net))" as NSString).draw(at: CGPoint(x: 48, y: y + 40), withAttributes: [.font: UIFont.systemFont(ofSize: 14)])
            }
            ("Paid to \(bank.bank) · ••\(bank.tail)" as NSString).draw(at: CGPoint(x: 48, y: 720), withAttributes: [.font: UIFont.systemFont(ofSize: 12)])
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(statement.title).pdf")
        try? data.write(to: url)
        return url
    }
}
