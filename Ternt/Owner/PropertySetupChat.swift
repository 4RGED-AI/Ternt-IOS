import PDFKit
import Supabase
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import Vision

/// Chat that finds a place, adds its units, then reads each management contract into the book.
struct PropertySetupChat: View {
    var communityID: String?
    var onLanded: (PropertyFocus) -> Void = { _ in }
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var lines: [SetupLine] = []
    @State private var beat: SetupBeat = .kind
    @State private var kindCommunity = true
    @State private var place: Community?
    @State private var units: [SetupUnit] = []
    @State private var proposed: [String] = []
    @State private var query = ""
    @State private var hits: [PlaceHit] = []
    @State private var nearby: [Community] = []
    @State private var here: MapPoint?
    @State private var picking = false
    @State private var other: ReadContract?
    @State private var otherFile = ""
    @State private var booked = false
    @State private var landed: PropertyFocus?
    @State private var opened = false
    @State private var pendingFiles: [URL] = []
    @State private var locationRefused = false
    @State private var meter = VoiceMeter()
    @State private var composerWidth: CGFloat = 0
    @State private var micWidth: CGFloat = 40

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(lines) { line in
                                Text(line.text)
                                    .modifier(LineBubble(mine: line.mine))
                                    .frame(maxWidth: .infinity, alignment: line.mine ? .trailing : .leading)
                            }
                            Color.clear.frame(height: 1).id("end")
                        }
                        .padding(22)
                    }
                    .onChange(of: lines.count) { _, _ in
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo("end", anchor: .bottom)
                        }
                    }
                }
                if beat == .place, query.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2, !hits.isEmpty {
                    placeHits
                }
                if showsField, beat == .unitName, !units.isEmpty {
                    composerBox { choiceRow(["That's all"]) }
                }
                if showsField {
                    composerBox { composerBar }
                } else if !choices.isEmpty {
                    composerBox { choiceRow(choices) }
                } else if beat == .contracts || beat == .done {
                    composerBox { contractRow }
                }
            }
            .background(palette.canvas)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .toolbarBackground(palette.canvas, for: .navigationBar)
        }
        .presentationDetents([.large])
        .presentationBackground(palette.canvas)
        .presentationDragIndicator(.visible)
        .onAppear(perform: open)
        .fileImporter(isPresented: $picking, allowedContentTypes: [.pdf, .image, .plainText], allowsMultipleSelection: true) { result in
            guard case .success(let urls) = result else { return }
            Task { await readFiles(urls) }
        }
        .task(id: query) { await search() }
    }

    private var canFinish: Bool {
        (booked || !units.isEmpty) && (beat == .contracts || beat == .done)
    }

    private var choices: [String] {
        if other != nil { return ["Set it up", "Skip"] }
        switch beat {
        case .kind:
            return ["Community", "Individual"]
        case .unitChoice:
            return ["One by one", "A range"]
        case .suggest:
            return ["No", "Yes"]
        case .unitName:
            return units.isEmpty ? [] : ["That's all"]
        case .rangeCheck:
            return ["Keep them", "Change them"]
        default:
            return []
        }
    }

    private var showsField: Bool {
        switch beat {
        case .looking, .place, .unitName, .rangeStart, .rangeEnd, .door:
            return true
        default:
            return false
        }
    }

    private var fieldExpanded: Bool {
        guard composerWidth > 1, !query.isEmpty else { return false }
        if query.contains(where: \.isNewline) { return true }
        let font = UIFont.preferredFont(forTextStyle: .body)
        let measured = ceil((query as NSString).size(withAttributes: [.font: font]).width)
        let available = composerWidth - micWidth - 40 - 28
        return measured > available
    }

    private var placeHits: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(hits) { hit in
                    Button {
                        Task { await pick(hit) }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hit.title)
                                .font(.body)
                                .foregroundStyle(palette.ink)
                            if !hit.subtitle.isEmpty {
                                Text(hit.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(palette.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(height: min(CGFloat(hits.count) * 58 + 12, 300))
        .scrollBounceBehavior(.basedOnSize)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(palette.line, lineWidth: 1)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 8)
    }

    private func composerBox<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(8)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(palette.line, lineWidth: 1)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 8)
    }

    private var composerBar: some View {
        ComposerLayout(expanded: fieldExpanded) {
            micControl
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { micWidth = $0 }
            messageField
            Button {
                submitField()
            } label: {
                Image(systemName: "arrow.up")
                    .foregroundStyle(palette.ink)
                    .frame(width: 40, height: 40)
                    .background(palette.fill, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Send")
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { composerWidth = $0 }
        .animation(.smooth(duration: 0.22), value: fieldExpanded)
    }

    private var messageField: some View {
        ZStack(alignment: .topLeading) {
            GrowingText(text: $query, ink: UIColor(palette.ink), tint: UIColor(palette.ink), appearance: palette == .dark ? .dark : .light)
            if query.isEmpty {
                Text(meter.error ?? fieldPrompt)
                    .font(.body)
                    .foregroundStyle(palette.tertiary)
                    .padding(.top, 8)
                    .allowsHitTesting(false)
            }
        }
    }

    private var fieldPrompt: String {
        if beat == .looking { return "Looking nearby" }
        if beat == .place, locationRefused { return "Type your society or address" }
        switch beat {
        case .place: return "Society or address"
        case .door: return "Door or house number"
        default: return "Unit number"
        }
    }

    private var micControl: some View {
        HStack(spacing: 8) {
            if meter.transcribing {
                ProgressView()
                    .frame(width: 40, height: 40)
            } else if meter.recording {
                Button {
                    Task { await hear() }
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.red, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop")
                .padding(.leading, 6)
                HStack(alignment: .center, spacing: 3) {
                    ForEach(meter.samples.indices, id: \.self) { index in
                        Capsule()
                            .fill(palette.ink)
                            .frame(width: 3, height: max(4, meter.samples[index] * 22))
                    }
                }
                .frame(height: 24)
                .padding(.trailing, 8)
            } else {
                Button {
                    meter.begin()
                } label: {
                    Image(systemName: "mic")
                        .foregroundStyle(palette.ink)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Microphone")
            }
        }
        .frame(height: 40)
        .background(palette.fill, in: Capsule())
        .animation(.smooth(duration: 0.28), value: meter.recording)
    }

    private func hear() async {
        guard let said = await meter.finish(), beat != .looking else { return }
        query = query.isEmpty ? said : "\(query) \(said)"
    }

    private func submitField() {
        if beat == .place, let hit = hits.first {
            Task { await pick(hit) }
        } else if beat != .looking {
            send()
        }
    }

    private func choiceRow(_ titles: [String]) -> some View {
        HStack(spacing: 8) {
            ForEach(titles, id: \.self) { title in
                Button {
                    choose(title)
                } label: {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(palette.fill, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var contractRow: some View {
        HStack(spacing: 8) {
            Button {
                picking = true
            } label: {
                Text("Upload")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(palette.fill, in: Capsule())
            }
            .buttonStyle(.plain)
            Menu {
                ForEach(ContractLibrary.samples) { sample in
                    Button(sample.fileName) { applySample(sample) }
                }
            } label: {
                Text("Samples")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(palette.fill, in: Capsule())
            }
            if canFinish {
                Button {
                    finish()
                } label: {
                    Text("Finish")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(palette.fill, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func open() {
        guard !opened else { return }
        opened = true
        if let communityID, let community = app.propertyBook.communities.first(where: { $0.id == communityID }) {
            kindCommunity = true
            place = Community(id: community.id, name: community.name, street: community.street, area: community.area, city: community.city, pincode: "", state: "")
            beat = .contracts
            say("Upload the contracts for \(community.name). I’ll read each one and add the units.")
        } else {
            beat = .kind
            say("Add a property. Is this a community, or an individual property?")
        }
        ContractLibrary.publish()
    }

    private func say(_ text: String) {
        lines.append(SetupLine(text: text, mine: false))
    }

    private func mine(_ text: String) {
        lines.append(SetupLine(text: text, mine: true))
    }

    private func choose(_ title: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        mine(title)
        switch title {
        case "Community":
            kindCommunity = true
            beginPlace()
        case "Individual":
            kindCommunity = false
            beginPlace()
        case "Yes":
            if let found = nearby.first { chose(found) }
        case "No":
            beat = .place
            say("Search for it below.")
        case "One by one":
            beat = .unitName
            say("Type one unit number and send it. Send the next when you’re ready.")
        case "A range":
            beat = .rangeStart
            say("What’s the first unit number?")
        case "That's all":
            beginContracts()
        case "Keep them":
            units = proposed.map { SetupUnit(number: $0) }
            proposed = []
            beginContracts()
        case "Change them":
            proposed = []
            beat = .rangeStart
            say("What’s the first unit number?")
        case "Set it up":
            commitOther()
        case "Skip":
            other = nil
            otherFile = ""
            say(uploadLine)
            continueFiles()
        default:
            break
        }
    }

    private func send() {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        query = ""
        mine(text)
        switch beat {
        case .unitName:
            if !units.contains(where: { $0.number.caseInsensitiveCompare(text) == .orderedSame }) {
                units.append(SetupUnit(number: text))
            }
            say("\(text) is on the list. Send another, or that’s all.")
        case .rangeStart:
            proposed = [text]
            beat = .rangeEnd
            say("And the last unit number?")
        case .rangeEnd:
            let first = proposed.first ?? ""
            if let span = UnitSpan.expand(from: first, to: text) {
                proposed = span
                beat = .rangeCheck
                say("\(span.count) units, \(span.first ?? first) through \(span.last ?? text). Keep these?")
            } else {
                say("Both numbers need the same wording, like Villa 12 and Villa 18.")
                beat = .rangeStart
                proposed = []
            }
        case .door:
            units = [SetupUnit(number: text)]
            beginContracts()
        default:
            break
        }
    }

    private func beginContracts() {
        beat = .contracts
        let count = units.count
        let lead = count == 1 ? "1 unit." : "\(count) units."
        say("\(lead) \(uploadLine)")
    }

    private var uploadLine: String {
        canFinish ? "Upload another contract, or finish." : "Upload another contract."
    }

    private func beginPlace() {
        beat = .place
        say(kindCommunity ? "Search for the community. I’ll use the place it resolves to." : "Search for the property. I’ll use the place it resolves to.")
        Task { await suggestNearby() }
    }

    private func suggestNearby() async {
        let point = await CommunityPlaces.locate()
        here = point
        locationRefused = point == nil
        guard place == nil, query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard let point else { return }
        let found = await CommunityPlaces.nearby(point)
        nearby = found
        guard place == nil, beat == .place, query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let spot = found.first else { return }
        beat = .suggest
        let area = spot.area.isEmpty ? spot.city : spot.area
        say(area.isEmpty ? "Are you in \(spot.name)?" : "Are you in \(spot.name), \(area)?")
    }

    private func search() async {
        let current = query
        try? await Task.sleep(for: .milliseconds(280))
        guard !Task.isCancelled, beat == .place else { return }
        hits = await CommunityPlaces.search(current, near: here)
    }

    private func pick(_ hit: PlaceHit) async {
        guard let community = await CommunityPlaces.details(hit.id) else { return }
        chose(community)
    }

    private func chose(_ community: Community) {
        place = community
        hits = []
        nearby = []
        query = ""
        let resolved = community.place.isEmpty ? community.name : "\(community.name), \(community.place)"
        mine(community.name)
        beat = .contracts
        if kindCommunity {
            say("\(resolved). Upload the contracts. I’ll read each one and add the units.")
        } else {
            say("\(resolved). Upload the contract. I’ll read it and add the property.")
        }
    }

    private func readFiles(_ urls: [URL]) async {
        for (index, url) in urls.enumerated() {
            await readFile(url)
            if other != nil {
                pendingFiles.append(contentsOf: urls.dropFirst(index + 1))
                return
            }
        }
    }

    private func continueFiles() {
        let next = pendingFiles
        pendingFiles = []
        guard !next.isEmpty else { return }
        Task { await readFiles(next) }
    }

    private func readFile(_ url: URL) async {
        let kept = ContractLibrary.keep(url)
        let name = kept.lastPathComponent
        await MainActor.run { say("Reading \(name).") }
        let outcome = await ContractReader.read(url: kept)
        await MainActor.run { take(outcome, file: name) }
    }

    private func applySample(_ sample: ContractSample) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        say("Reading \(sample.fileName).")
        Task {
            let outcome = await ContractReader.interpret(sample.text)
            await MainActor.run { take(outcome, file: sample.fileName) }
        }
    }

    private func take(_ outcome: ContractOutcome, file: String) {
        if let problem = outcome.problem {
            say("\(file): \(problem)")
            return
        }
        let read = outcome.read
        guard read.found else {
            say("I couldn’t read an owner, a unit, or a term in \(file).")
            return
        }
        if !matches(read) {
            other = read
            otherFile = file
            let whereText = [read.community, read.city].filter { !$0.isEmpty }.joined(separator: ", ")
            let unit = read.unit.isEmpty ? "a unit" : read.unit
            say("This contract is for \(unit) at \(whereText). I can set that property up from the contract.")
            return
        }
        store(read, file: file)
    }

    private func matches(_ read: ReadContract) -> Bool {
        guard let place, !read.community.isEmpty else { return true }
        if read.community.caseInsensitiveCompare(place.name) == .orderedSame { return true }
        if place.name.localizedStandardContains(read.community) { return true }
        if read.community.localizedStandardContains(place.name) { return true }
        return false
    }

    private func store(_ read: ReadContract, file: String) {
        let fallback = kindCommunity ? "" : (place?.name ?? "")
        let number = read.unit.isEmpty ? (units.count == 1 ? units[0].number : fallback) : read.unit
        guard !number.isEmpty else {
            say("I couldn’t tell which unit \(file) belongs to.")
            return
        }
        let detail: String
        if let index = units.firstIndex(where: { $0.number.caseInsensitiveCompare(number) == .orderedSame }) {
            units[index].apply(read, file: file)
            detail = spoken(units[index], file: file)
        } else {
            var unit = SetupUnit(number: number)
            unit.apply(read, file: file)
            units.append(unit)
            detail = spoken(unit, file: file)
        }
        say(read.notes.isEmpty ? detail : "\(detail) \(read.notes)")
        say(uploadLine)
    }

    private func spoken(_ unit: SetupUnit, file: String) -> String {
        let term = PropertyUnit.leaseLabel(start: unit.start, end: unit.end)
        let services = unit.services.isEmpty ? "no services listed" : unit.services.joined(separator: ", ")
        var line = "\(file): \(unit.number), \(unit.owner.isEmpty ? "no owner" : unit.owner)"
        if !unit.phone.isEmpty { line += ", \(unit.phone)" }
        line += ", \(term), \(services)."
        if !unit.gaps.isEmpty {
            line += " Still open: \(unit.gaps.joined(separator: ", "))."
        }
        return line
    }

    private func commitOther() {
        guard let read = other else { return }
        var book = app.propertyBook
        let file = otherFile
        if read.individual {
            let spot = [read.area, read.city].filter { !$0.isEmpty }.joined(separator: ", ")
            let draft = SetupUnit(number: read.unit.isEmpty ? read.community : read.unit).filled(read, file: file)
            let unitID = upsert(draft, communityID: nil, placeName: spot.isEmpty ? read.community : spot, book: &book)
            landed = .unit(unitID)
            say("\(draft.number) is on the book as its own property.")
        } else {
            let id = ensureCommunity(read, book: &book)
            let draft = SetupUnit(number: read.unit.isEmpty ? "1" : read.unit).filled(read, file: file)
            _ = upsert(draft, communityID: id, placeName: nil, book: &book)
            landed = .community(id)
            say("\(read.community) \(draft.number) is on the book.")
        }
        app.saveProperty(book)
        booked = true
        other = nil
        otherFile = ""
        say(uploadLine)
        continueFiles()
    }

    private func finish() {
        var target = landed
        if !units.isEmpty, let place {
            var book = app.propertyBook
            if let communityID {
                for unit in units {
                    _ = upsert(unit, communityID: communityID, placeName: nil, book: &book)
                }
                target = .community(communityID)
            } else if kindCommunity {
                let id = ensureCommunity(named: place.name, city: place.city, area: place.area, street: place.street, book: &book)
                if book.community.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    book.community = place.name
                }
                for unit in units {
                    _ = upsert(unit, communityID: id, placeName: nil, book: &book)
                }
                target = .community(id)
            } else {
                let spot = [place.area, place.city].filter { !$0.isEmpty }.joined(separator: ", ")
                let named = spot.isEmpty ? place.name : spot
                var unitID: String?
                for unit in units {
                    unitID = upsert(unit, communityID: nil, placeName: named, book: &book)
                }
                if let unitID { target = .unit(unitID) }
            }
            app.saveProperty(book)
        }
        if let target { onLanded(target) }
        dismiss()
    }

    private func ensureCommunity(_ read: ReadContract, book: inout PropertyBook) -> String {
        ensureCommunity(named: read.community, city: read.city, area: read.area, street: "", book: &book)
    }

    private func ensureCommunity(named: String, city: String, area: String, street: String, book: inout PropertyBook) -> String {
        if let existing = book.communities.first(where: { $0.name.caseInsensitiveCompare(named) == .orderedSame }) {
            return existing.id
        }
        let id = UUID().uuidString
        book.communities.append(PropertyCommunity(id: id, name: named, occupancy: .vacant, city: city, area: area, street: street))
        return id
    }

    @discardableResult
    private func upsert(_ draft: SetupUnit, communityID: String?, placeName: String?, book: inout PropertyBook) -> String {
        let index = book.units.firstIndex { unit in
            guard unit.number.caseInsensitiveCompare(draft.number) == .orderedSame else { return false }
            if let communityID { return unit.communityID == communityID }
            return unit.communityID == nil && (unit.place ?? "").caseInsensitiveCompare(placeName ?? "") == .orderedSame
        }
        if let index {
            var unit = book.units[index]
            unit.occupancy = draft.occupancy
            if !draft.owner.isEmpty { unit.ownerName = draft.owner }
            if !draft.phone.isEmpty { unit.ownerPhone = draft.phone }
            if !draft.contract.isEmpty { unit.contractName = draft.contract }
            if !draft.services.isEmpty { unit.covered = draft.services }
            if !draft.start.isEmpty { unit.termStart = draft.start }
            if !draft.end.isEmpty { unit.termEnd = draft.end }
            if let advance = draft.advance { unit.advance = advance }
            if let pets = draft.pets { unit.pets = pets }
            if let maintenance = draft.maintenance { unit.maintenance = maintenance }
            book.units[index] = unit
            return unit.id
        }
        let id = UUID().uuidString
        book.units.append(PropertyUnit(
            id: id,
            number: draft.number,
            occupancy: draft.occupancy,
            rent: 0,
            maintenance: draft.maintenance ?? 0,
            advance: draft.advance ?? 0,
            pets: draft.pets ?? false,
            communityID: communityID,
            place: communityID == nil ? placeName : nil,
            ownerName: draft.owner,
            ownerPhone: draft.phone,
            contractName: draft.contract,
            covered: draft.services,
            termStart: draft.start,
            termEnd: draft.end
        ))
        return id
    }
}

private enum SetupBeat {
    case kind
    case looking
    case suggest
    case place
    case unitChoice
    case unitName
    case rangeStart
    case rangeEnd
    case rangeCheck
    case door
    case contracts
    case done
}

private struct SetupLine: Identifiable {
    var id = UUID()
    var text: String
    var mine: Bool
}

private struct SetupUnit: Identifiable {
    var id = UUID().uuidString
    var number: String
    var owner = ""
    var phone = ""
    var start = ""
    var end = ""
    var occupancy: Occupancy = .vacant
    var services: [String] = []
    var contract = ""
    var advance: Int?
    var pets: Bool?
    var maintenance: Int?
    var gaps: [String] = []

    mutating func apply(_ read: ReadContract, file: String) {
        let filled = self.filled(read, file: file)
        owner = filled.owner
        phone = filled.phone
        start = filled.start
        end = filled.end
        occupancy = filled.occupancy
        services = filled.services
        contract = filled.contract
        advance = filled.advance
        pets = filled.pets
        maintenance = filled.maintenance
        gaps = filled.gaps
    }

    func filled(_ read: ReadContract, file: String) -> SetupUnit {
        var copy = self
        if !read.owner.isEmpty { copy.owner = read.owner }
        if !read.phone.isEmpty { copy.phone = read.phone }
        if !read.start.isEmpty { copy.start = read.start }
        if !read.end.isEmpty { copy.end = read.end }
        copy.occupancy = read.occupancy
        if !read.services.isEmpty { copy.services = read.services }
        if let advance = read.advance { copy.advance = advance }
        if let pets = read.pets { copy.pets = pets }
        if let maintenance = read.maintenance { copy.maintenance = maintenance }
        copy.contract = file
        copy.gaps = []
        if copy.owner.isEmpty { copy.gaps.append("owner") }
        if copy.phone.isEmpty { copy.gaps.append("phone") }
        if copy.start.isEmpty || copy.end.isEmpty { copy.gaps.append("term") }
        if copy.services.isEmpty { copy.gaps.append("services") }
        return copy
    }
}

private enum UnitSpan {
    static func expand(from first: String, to last: String) -> [String]? {
        guard let start = tail(first), let end = tail(last) else { return nil }
        guard start.prefix.caseInsensitiveCompare(end.prefix) == .orderedSame, start.number <= end.number else { return nil }
        let count = end.number - start.number + 1
        guard (1...24).contains(count) else { return nil }
        let width = max(start.width, end.width)
        return (start.number...end.number).map { number in
            start.prefix + String(format: "%0\(width)d", number)
        }
    }

    private struct Tail {
        var prefix: String
        var number: Int
        var width: Int
    }

    private static func tail(_ text: String) -> Tail? {
        let scalars = Array(text)
        var index = scalars.count
        while index > 0, scalars[index - 1].isNumber { index -= 1 }
        let digits = String(scalars[index...])
        guard let number = Int(digits), !digits.isEmpty else { return nil }
        return Tail(prefix: String(scalars[..<index]), number: number, width: digits.count)
    }
}

struct ReadContract {
    var community = ""
    var city = ""
    var area = ""
    var unit = ""
    var owner = ""
    var phone = ""
    var start = ""
    var end = ""
    var occupancy: Occupancy = .vacant
    var services: [String] = []
    var advance: Int?
    var pets: Bool?
    var maintenance: Int?
    var individual = false
    var notes = ""

    var found: Bool {
        !owner.isEmpty || !unit.isEmpty || !start.isEmpty
    }
}

private final class ResumeOnce: @unchecked Sendable {
    private var continuation: CheckedContinuation<String, Never>?
    private let lock = NSLock()

    init(_ continuation: CheckedContinuation<String, Never>) {
        self.continuation = continuation
    }

    func resume(_ text: String) {
        lock.lock()
        let current = continuation
        continuation = nil
        lock.unlock()
        current?.resume(returning: text)
    }
}

struct ContractOutcome {
    var read = ReadContract()
    var problem: String?
}

private struct ContractRequest: Encodable {
    var text: String
}

private struct ContractReply: Decodable {
    var contract: ContractFields
}

private struct ContractFields: Decodable {
    var community: String?
    var kind: String?
    var city: String?
    var area: String?
    var unit: String?
    var owner: String?
    var phone: String?
    var start: String?
    var end: String?
    var occupancy: String?
    var advance: LooseInt?
    var pets: LooseBool?
    var maintenance: LooseInt?
    var services: LooseList?
    var notes: String?

    func make() -> ReadContract {
        var read = ReadContract()
        read.community = community?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        read.city = city?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        read.area = area?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        read.unit = unit?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        read.owner = owner?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        read.phone = phone?.filter(\.isNumber) ?? ""
        read.start = Self.day(start)
        read.end = Self.day(end)
        read.occupancy = ContractReader.occupancy(occupancy ?? "")
        read.individual = (kind ?? "").localizedStandardContains("individual")
        let named = services?.values ?? []
        read.services = ContractWork.allCases.map(\.rawValue).filter { service in
            named.contains { $0.localizedStandardContains(service) }
        }
        if let amount = advance?.value { read.advance = amount }
        read.pets = pets?.value
        if let amount = maintenance?.value { read.maintenance = amount }
        read.notes = notes?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return read
    }

    private static func day(_ text: String?) -> String {
        let raw = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if raw.count == 10, raw.contains("-") { return raw }
        return ""
    }
}

private struct LooseInt: Decodable {
    var value: Int
    init(from decoder: Decoder) throws {
        let box = try decoder.singleValueContainer()
        if let number = try? box.decode(Int.self) {
            value = number
        } else if let number = try? box.decode(Double.self) {
            value = Int(number)
        } else if let text = try? box.decode(String.self) {
            value = Int(text.filter(\.isNumber)) ?? 0
        } else {
            value = 0
        }
    }
}

private struct LooseBool: Decodable {
    var value: Bool?
    init(from decoder: Decoder) throws {
        let box = try decoder.singleValueContainer()
        if box.decodeNil() {
            value = nil
        } else if let flag = try? box.decode(Bool.self) {
            value = flag
        } else if let text = try? box.decode(String.self) {
            let lower = text.lowercased()
            if lower == "yes" || lower == "true" { value = true }
            else if lower == "no" || lower == "false" { value = false }
            else { value = nil }
        } else {
            value = nil
        }
    }
}

private struct LooseList: Decodable {
    var values: [String]
    init(from decoder: Decoder) throws {
        let box = try decoder.singleValueContainer()
        if let list = try? box.decode([String].self) {
            values = list
        } else if let text = try? box.decode(String.self) {
            values = text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        } else {
            values = []
        }
    }
}

enum ContractReader {
    static func read(url: URL) async -> ContractOutcome {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        return await interpret(await text(from: url))
    }

    static func interpret(_ text: String) async -> ContractOutcome {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 20 else {
            return ContractOutcome(problem: "That file has no readable text.")
        }
        do {
            let reply: ContractReply = try await TernedBackend.client.functions.invoke(
                "contract",
                options: FunctionInvokeOptions(body: ContractRequest(text: String(trimmed.prefix(80_000))))
            )
            return ContractOutcome(read: reply.contract.make())
        } catch {
            return ContractOutcome(problem: "The read failed. Try it again.")
        }
    }

    static func parse(_ text: String) -> ReadContract {
        var read = ReadContract()
        let rows = text.split(whereSeparator: \.isNewline).map(String.init)
        func value(_ labels: [String]) -> String {
            for row in rows {
                let parts = row.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
                guard parts.count == 2 else { continue }
                let label = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
                guard labels.contains(where: { $0.caseInsensitiveCompare(label) == .orderedSame }) else { continue }
                return parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            }
            return ""
        }
        read.community = value(["Community", "Property"])
        read.city = value(["City"])
        read.area = value(["Area"])
        read.unit = value(["Unit", "Door"])
        read.owner = value(["Owner", "Owner name"])
        read.phone = value(["Phone", "Mobile", "Owner phone"])
        read.start = value(["Start", "Term start"])
        read.end = value(["End", "Term end"])
        read.occupancy = occupancy(value(["Occupancy"]))
        read.individual = value(["Kind"]).localizedStandardContains("individual")
        let services = value(["Services", "Covered"])
        read.services = ContractWork.allCases.map(\.rawValue).filter { services.localizedStandardContains($0) }
        let advance = value(["Advance"])
        if !advance.isEmpty { read.advance = Int(advance.filter(\.isNumber)) ?? 0 }
        let pets = value(["Pets"]).lowercased()
        if pets == "yes" || pets == "no" { read.pets = pets == "yes" }
        let maintenance = value(["Maintenance", "Maint"])
        if !maintenance.isEmpty { read.maintenance = Int(maintenance.filter(\.isNumber)) ?? 0 }
        return read
    }

    private static func text(from url: URL) async -> String {
        let ext = url.pathExtension.lowercased()
        if ext == "pdf", let document = PDFDocument(url: url) {
            return (0..<document.pageCount).compactMap { document.page(at: $0)?.string }.joined(separator: "\n")
        }
        if let image = UIImage(contentsOfFile: url.path), let cg = image.cgImage {
            return await recognize(cg)
        }
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }

    private static func recognize(_ image: CGImage) async -> String {
        await withCheckedContinuation { continuation in
            let box = ResumeOnce(continuation)
            let request = VNRecognizeTextRequest { request, _ in
                let lines = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string } ?? []
                box.resume(lines.joined(separator: "\n"))
            }
            request.recognitionLevel = .accurate
            do {
                try VNImageRequestHandler(cgImage: image).perform([request])
            } catch {
                box.resume("")
            }
        }
    }

    static func occupancy(_ text: String) -> Occupancy {
        let lower = text.lowercased()
        if lower.contains("notice") { return .notice }
        if lower.contains("tenant") { return .tenant }
        if lower.contains("construction") { return .construction }
        if lower.contains("ready") { return .ready }
        if lower.contains("owner") { return .owner }
        return .vacant
    }
}

struct ContractSample: Identifiable {
    var id: String { fileName }
    var fileName: String
    var text: String
}

enum ContractLibrary {
    /// Copies the bundled contracts into Files so they can be uploaded from On My iPhone.
    static func file(named name: String) -> URL? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let stored = folder.appendingPathComponent(trimmed)
        if FileManager.default.fileExists(atPath: stored.path) { return stored }
        let base = (trimmed as NSString).deletingPathExtension
        let ext = (trimmed as NSString).pathExtension
        return Bundle.main.url(forResource: base, withExtension: ext.isEmpty ? nil : ext)
    }

    /// Keeps an uploaded contract in Files under the name the unit shows.
    static func keep(_ url: URL) -> URL {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let dest = folder.appendingPathComponent(url.lastPathComponent)
        if dest.path == url.path { return dest }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: dest.path) {
            try? FileManager.default.removeItem(at: dest)
        }
        do {
            try FileManager.default.copyItem(at: url, to: dest)
            return dest
        } catch {
            return url
        }
    }

    private static var folder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Contracts", isDirectory: true)
    }

    static func publish() {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let bundled = Bundle.main.urls(forResourcesWithExtension: "pdf", subdirectory: "Contracts")
            ?? Bundle.main.urls(forResourcesWithExtension: "pdf", subdirectory: nil)
            ?? []
        let names = Set(samples.map(\.fileName))
        for url in bundled where names.contains(url.lastPathComponent) {
            let dest = folder.appendingPathComponent(url.lastPathComponent)
            if FileManager.default.fileExists(atPath: dest.path) {
                try? FileManager.default.removeItem(at: dest)
            }
            try? FileManager.default.copyItem(at: url, to: dest)
        }
    }

    static let samples: [ContractSample] = [
        paper("Palm Meadows Villa 12.pdf", community: "Palm Meadows", city: "Bengaluru", area: "Whitefield", unit: "Villa 12", owner: "Ananya Rao", phone: "9845012212", start: "2026-01-01", end: "2026-11-30", occupancy: "Owner occupied", services: "AC maintenance, Plumbing, Electrical, Repairs", advance: "54000", pets: "No", maintenance: "3200"),
        paper("Palm Meadows Villa 18.pdf", community: "Palm Meadows", city: "Bengaluru", area: "Whitefield", unit: "Villa 18", owner: "Rohan Shetty", phone: "9845077330", start: "2026-04-01", end: "2028-03-31", occupancy: "Tenant occupied", services: "Plumbing, Electrical, Repairs", advance: "45000", pets: "Yes", maintenance: "1800"),
        paper("Palm Meadows Villa 7.pdf", community: "Palm Meadows", city: "Bengaluru", area: "Whitefield", unit: "Villa 7", owner: "Meera Krishnan", phone: "", start: "2025-07-01", end: "2026-06-30", occupancy: "Notice", services: "AC maintenance, Electrical", advance: "28000", pets: "No", maintenance: "900"),
        paper("Palm Meadows Villa 21.pdf", community: "Palm Meadows", city: "Bengaluru", area: "Whitefield", unit: "Villa 21", owner: "Divya Nair", phone: "9845099001", start: "2026-02-01", end: "", occupancy: "Vacant", services: "Repairs", advance: "42000", pets: "No", maintenance: "2100"),
        paper("Bay Breeze A-101.pdf", community: "Bay Breeze", city: "Chennai", area: "Besant Nagar", unit: "A-101", owner: "R. Krishnan", phone: "9840011001", start: "2026-01-01", end: "2026-11-30", occupancy: "Owner occupied", services: "AC maintenance, Plumbing, Electrical, Repairs", advance: "66000", pets: "No", maintenance: "1500"),
        paper("Bay Breeze A-102.pdf", community: "Bay Breeze", city: "Chennai", area: "Besant Nagar", unit: "A-102", owner: "S. Lakshmi", phone: "9840011002", start: "2026-02-01", end: "2026-12-31", occupancy: "Tenant occupied", services: "Plumbing, Electrical", advance: "50000", pets: "Yes", maintenance: "2000"),
        paper("Indiranagar 14.pdf", community: "Indiranagar", city: "Bengaluru", area: "Indiranagar", unit: "14", owner: "Karthik Menon", phone: "9841122334", start: "2025-09-01", end: "2026-08-31", occupancy: "Owner occupied", services: "AC maintenance, Plumbing, Electrical, Repairs", advance: "84000", pets: "Yes", maintenance: "1600", individual: true),
        paper("Kalakshetra 3.pdf", community: "Kalakshetra Colony", city: "Chennai", area: "Kalakshetra Colony", unit: "3", owner: "V. Natarajan", phone: "9842211008", start: "2026-03-01", end: "2027-02-28", occupancy: "Tenant occupied", services: "Plumbing, Repairs", advance: "24000", pets: "No", maintenance: "700", individual: true),
        paper("Sreshta Samudra A-201.pdf", community: "Sreshta Samudra", city: "Chennai", area: "Thiruvanmiyur", unit: "A-201", owner: "Kavitha Raman", phone: "9842214455", start: "2026-01-01", end: "2027-12-31", occupancy: "Owner occupied", services: "AC maintenance, Plumbing, Electrical, Repairs", advance: "96000", pets: "No", maintenance: "2500"),
        paper("Sea Breeze.pdf", community: "Sea Breeze", city: "Mumbai", area: "Mumbai", unit: "Yacht", owner: "Rohan Kapoor", phone: "9845017781", start: "2026-01-01", end: "2027-12-31", occupancy: "Owner occupied", services: "Electrical, Repairs", advance: "500000", pets: "No", maintenance: "85000", individual: true),
        paper("VT-TRY.pdf", community: "VT-TRY", city: "Bengaluru", area: "Bengaluru", unit: "Private jet", owner: "Anika Shah", phone: "9845017782", start: "2026-03-01", end: "2028-02-29", occupancy: "Owner occupied", services: "Repairs", advance: "0", pets: "No", maintenance: "120000", individual: true)
    ]

    private static func paper(_ file: String, community: String, city: String, area: String, unit: String, owner: String, phone: String, start: String, end: String, occupancy: String, services: String, advance: String, pets: String, maintenance: String, individual: Bool = false) -> ContractSample {
        let kind = individual ? "Individual" : "Community"
        let text = """
        PROPERTY MANAGEMENT AGREEMENT
        Community: \(community)
        Kind: \(kind)
        City: \(city)
        Area: \(area)
        Unit: \(unit)
        Owner: \(owner)
        Phone: \(phone)
        Start: \(start)
        End: \(end)
        Occupancy: \(occupancy)
        Advance: \(advance)
        Pets: \(pets)
        Maintenance: \(maintenance)
        Services: \(services)
        The manager carries out the services named above for this term.
        """
        return ContractSample(fileName: file, text: text)
    }
}
