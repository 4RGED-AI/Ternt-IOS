import Foundation
import Supabase

enum AccountKind {
    static let key = "account-kind"

    static func set(_ role: Role) {
        UserDefaults.standard.set(role.rawValue, forKey: key)
    }

    static var current: Role? {
        guard let raw = UserDefaults.standard.string(forKey: key) else { return nil }
        return Role(rawValue: raw)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

enum Occupancy: String, Codable, CaseIterable, Identifiable {
    case owner = "Owner occupied"
    case tenant = "Tenant occupied"
    case notice = "Notice"
    case construction = "Vacant, under construction"
    case ready = "Vacant, ready to rent"
    case vacant = "Vacant"

    var id: String { rawValue }

    var group: String {
        switch self {
        case .owner, .tenant: "Occupied"
        case .notice: "Notice"
        case .construction, .ready, .vacant: "Vacant"
        }
    }
}

enum Trade: String, Codable, CaseIterable, Identifiable {
    case plumber = "Plumber"
    case carpenter = "Carpenter"
    case electrician = "Electrician"
    case custom = "Custom"

    var id: String { rawValue }
}

/// Who a property manager employs. Managed workers open their jobs from the worker gate.
enum StaffSeat: String, Codable, Identifiable {
    case worker = "Worker"
    case job = "Job worker"

    var id: String { rawValue }
}

enum BookScope: String, Codable {
    case units
    case community
}

/// What the top menu is showing. All of the book, one community, or one unit.
enum PropertyFocus: Hashable {
    case all
    case community(String)
    case unit(String)
}

struct PropertyCommunity: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var occupancy: Occupancy
    var city: String
    var area: String
    var street: String

    init(id: String, name: String, occupancy: Occupancy, city: String = "", area: String = "", street: String = "") {
        self.id = id
        self.name = name
        self.occupancy = occupancy
        self.city = city
        self.area = area
        self.street = street
    }

    enum CodingKeys: String, CodingKey {
        case id, name, occupancy, city, area, street
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decode(String.self, forKey: .id)
        name = try box.decode(String.self, forKey: .name)
        occupancy = try box.decode(Occupancy.self, forKey: .occupancy)
        city = try box.decodeIfPresent(String.self, forKey: .city) ?? ""
        area = try box.decodeIfPresent(String.self, forKey: .area) ?? ""
        street = try box.decodeIfPresent(String.self, forKey: .street) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: CodingKeys.self)
        try box.encode(id, forKey: .id)
        try box.encode(name, forKey: .name)
        try box.encode(occupancy, forKey: .occupancy)
        try box.encode(city, forKey: .city)
        try box.encode(area, forKey: .area)
        try box.encode(street, forKey: .street)
    }
}

/// Maintenance the manager owes this owner under the contract. Anything else is a job posting.
enum ContractWork: String, CaseIterable, Identifiable {
    case ac = "AC maintenance"
    case plumbing = "Plumbing"
    case electrical = "Electrical"
    case repairs = "Repairs"

    var id: String { rawValue }
}

struct PropertyUnit: Identifiable, Codable, Equatable {
    var id: String
    var number: String
    var occupancy: Occupancy
    var rent: Int
    var maintenance: Int
    /// Amount held for the term, in rupees.
    var advance: Int = 0
    var pets: Bool = false
    /// Set when this unit belongs to a community the manager runs. Empty means it stands alone.
    var communityID: String? = nil
    /// Name of a community the manager does not run, for a single unit.
    var place: String? = nil
    var ownerName: String = ""
    var ownerPhone: String = ""
    /// File name of the contract kept for this unit.
    var contractName: String = ""
    /// ContractWork raw values this owner gets from the manager.
    var covered: [String] = []
    /// Contract start and end, yyyy-MM-dd.
    var termStart: String = ""
    var termEnd: String = ""
    var ownerEmail: String = ""
    /// The manager asked this owner to open the unit on their own account.
    var invited: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, number, occupancy, rent, maintenance, advance, pets, communityID, place, ownerName, ownerPhone, contractName, covered, termStart, termEnd, ownerEmail, invited
    }

    init(id: String, number: String, occupancy: Occupancy, rent: Int, maintenance: Int, advance: Int = 0, pets: Bool = false, communityID: String? = nil, place: String? = nil, ownerName: String = "", ownerPhone: String = "", contractName: String = "", covered: [String] = [], termStart: String = "", termEnd: String = "") {
        self.id = id
        self.number = number
        self.occupancy = occupancy
        self.rent = rent
        self.maintenance = maintenance
        self.advance = advance
        self.pets = pets
        self.communityID = communityID
        self.place = place
        self.ownerName = ownerName
        self.ownerPhone = ownerPhone
        self.contractName = contractName
        self.covered = covered
        self.termStart = termStart
        self.termEnd = termEnd
    }

    var leaseLabel: String {
        Self.leaseLabel(start: termStart, end: termEnd)
    }

    static func leaseLabel(start: String, end: String) -> String {
        let parser = DateFormatter()
        parser.calendar = Calendar(identifier: .gregorian)
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let open = parser.date(from: start), let close = parser.date(from: end), close > open else { return "—" }
        let months = Calendar.current.dateComponents([.month], from: open, to: close).month ?? 0
        let left = open.formatted(.dateTime.month(.abbreviated).year())
        let right = close.formatted(.dateTime.month(.abbreviated).year())
        return "\(max(1, months)) mo · \(left)–\(right)"
    }

    /// Fields a contract still has not filled. The community card asks for these.
    var reviewNotes: [String] {
        var notes: [String] = []
        if ownerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { notes.append("owner") }
        if ownerPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { notes.append("phone") }
        if termStart.isEmpty || termEnd.isEmpty { notes.append("term") }
        if covered.isEmpty { notes.append("services") }
        if maintenance <= 0 { notes.append("maintenance") }
        return notes
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decode(String.self, forKey: .id)
        number = try box.decode(String.self, forKey: .number)
        occupancy = try box.decode(Occupancy.self, forKey: .occupancy)
        rent = try box.decode(Int.self, forKey: .rent)
        maintenance = try box.decode(Int.self, forKey: .maintenance)
        advance = try box.decodeIfPresent(Int.self, forKey: .advance) ?? 0
        pets = try box.decodeIfPresent(Bool.self, forKey: .pets) ?? false
        communityID = try box.decodeIfPresent(String.self, forKey: .communityID)
        place = try box.decodeIfPresent(String.self, forKey: .place)
        ownerName = try box.decodeIfPresent(String.self, forKey: .ownerName) ?? ""
        ownerPhone = try box.decodeIfPresent(String.self, forKey: .ownerPhone) ?? ""
        contractName = try box.decodeIfPresent(String.self, forKey: .contractName) ?? ""
        covered = try box.decodeIfPresent([String].self, forKey: .covered) ?? []
        termStart = try box.decodeIfPresent(String.self, forKey: .termStart) ?? ""
        termEnd = try box.decodeIfPresent(String.self, forKey: .termEnd) ?? ""
        ownerEmail = try box.decodeIfPresent(String.self, forKey: .ownerEmail) ?? ""
        invited = try box.decodeIfPresent(Bool.self, forKey: .invited) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: CodingKeys.self)
        try box.encode(id, forKey: .id)
        try box.encode(number, forKey: .number)
        try box.encode(occupancy, forKey: .occupancy)
        try box.encode(rent, forKey: .rent)
        try box.encode(maintenance, forKey: .maintenance)
        try box.encode(advance, forKey: .advance)
        try box.encode(pets, forKey: .pets)
        try box.encodeIfPresent(communityID, forKey: .communityID)
        try box.encodeIfPresent(place, forKey: .place)
        try box.encode(ownerName, forKey: .ownerName)
        try box.encode(ownerPhone, forKey: .ownerPhone)
        try box.encode(contractName, forKey: .contractName)
        try box.encode(covered, forKey: .covered)
        try box.encode(termStart, forKey: .termStart)
        try box.encode(termEnd, forKey: .termEnd)
        try box.encode(ownerEmail, forKey: .ownerEmail)
        try box.encode(invited, forKey: .invited)
    }
}

struct PropertyStaff: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var trade: Trade
    var customTrade: String
    var phone: String
    /// A worker belongs to the property manager. A job worker is sent out on jobs.
    var seat: StaffSeat = .job

    var label: String {
        if seat == .worker { return StaffSeat.worker.rawValue }
        if trade == .custom {
            let named = customTrade.trimmingCharacters(in: .whitespaces)
            return named.isEmpty ? "Custom" : named
        }
        return trade.rawValue
    }

    enum CodingKeys: String, CodingKey {
        case id, name, trade, customTrade, phone, seat
    }

    init(id: String, name: String, trade: Trade, customTrade: String, phone: String, seat: StaffSeat = .job) {
        self.id = id
        self.name = name
        self.trade = trade
        self.customTrade = customTrade
        self.phone = phone
        self.seat = seat
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decode(String.self, forKey: .id)
        name = try box.decode(String.self, forKey: .name)
        trade = try box.decode(Trade.self, forKey: .trade)
        customTrade = try box.decodeIfPresent(String.self, forKey: .customTrade) ?? ""
        phone = try box.decodeIfPresent(String.self, forKey: .phone) ?? ""
        seat = try box.decodeIfPresent(StaffSeat.self, forKey: .seat) ?? .job
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: CodingKeys.self)
        try box.encode(id, forKey: .id)
        try box.encode(name, forKey: .name)
        try box.encode(trade, forKey: .trade)
        try box.encode(customTrade, forKey: .customTrade)
        try box.encode(phone, forKey: .phone)
        try box.encode(seat, forKey: .seat)
    }
}

enum ServiceKind: String, Codable {
    case maintenance
    case job
}

struct ServiceJob: Identifiable, Codable, Equatable {
    var id: String
    var unitID: String
    var title: String
    var done: Bool
    /// Set when the request covers a whole community and no single unit.
    var communityID: String? = nil
    /// Maintenance is assigned to the manager's workers. A job is posted for any job worker to pick up.
    var kind: ServiceKind = .maintenance
    var assignees: [String] = []
    var day: String = ""
    var clock: String = ""
    var fee: Int = 0

    enum CodingKeys: String, CodingKey {
        case id, unitID, title, done, communityID, kind, assignees, day, clock, fee
    }

    init(id: String, unitID: String, title: String, done: Bool, communityID: String? = nil, kind: ServiceKind = .maintenance, assignees: [String] = [], day: String = "", clock: String = "", fee: Int = 0) {
        self.id = id
        self.unitID = unitID
        self.title = title
        self.done = done
        self.communityID = communityID
        self.kind = kind
        self.assignees = assignees
        self.day = day
        self.clock = clock
        self.fee = fee
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decode(String.self, forKey: .id)
        unitID = try box.decodeIfPresent(String.self, forKey: .unitID) ?? ""
        title = try box.decodeIfPresent(String.self, forKey: .title) ?? ""
        done = try box.decodeIfPresent(Bool.self, forKey: .done) ?? false
        communityID = try box.decodeIfPresent(String.self, forKey: .communityID)
        kind = try box.decodeIfPresent(ServiceKind.self, forKey: .kind) ?? .maintenance
        assignees = try box.decodeIfPresent([String].self, forKey: .assignees) ?? []
        day = try box.decodeIfPresent(String.self, forKey: .day) ?? ""
        clock = try box.decodeIfPresent(String.self, forKey: .clock) ?? ""
        fee = try box.decodeIfPresent(Int.self, forKey: .fee) ?? 0
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: CodingKeys.self)
        try box.encode(id, forKey: .id)
        try box.encode(unitID, forKey: .unitID)
        try box.encode(title, forKey: .title)
        try box.encode(done, forKey: .done)
        try box.encodeIfPresent(communityID, forKey: .communityID)
        try box.encode(kind, forKey: .kind)
        try box.encode(assignees, forKey: .assignees)
        try box.encode(day, forKey: .day)
        try box.encode(clock, forKey: .clock)
        try box.encode(fee, forKey: .fee)
    }
}

struct LedgerLine: Identifiable, Codable, Equatable {
    var id: String
    var unitID: String
    var incoming: Bool
    var rent: Bool
    var title: String
    var amount: Int
    var day: String
}

enum BookSpan: String, CaseIterable, Identifiable {
    case month = "Month-to-date"
    case year = "Year-to-date"

    var id: String { rawValue }

    var title: String {
        let now = Date.now
        switch self {
        case .month:
            let month = now.formatted(.dateTime.month(.abbreviated).year())
            return "Month-to-date (\(month))"
        case .year:
            let year = now.formatted(.dateTime.year())
            return "Year-to-date (\(year))"
        }
    }

    var short: String {
        switch self {
        case .month: "MTD"
        case .year: "YTD"
        }
    }

    var months: Int {
        let now = Date.now
        let month = Calendar.current.component(.month, from: now)
        return self == .month ? 1 : max(1, month)
    }

    func contains(_ day: String) -> Bool {
        let parts = day.split(separator: "-")
        guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]) else { return false }
        let now = Date.now
        let thisYear = Calendar.current.component(.year, from: now)
        let thisMonth = Calendar.current.component(.month, from: now)
        guard year == thisYear, month <= thisMonth else { return false }
        return self == .year || month == thisMonth
    }
}

struct PropertyBook: Codable, Equatable {
    var community: String
    var scope: BookScope
    var units: [PropertyUnit]
    var staff: [PropertyStaff]
    var jobs: [ServiceJob]
    var ownerContact: String
    var ownerStatus: String
    var communityOccupancy: Occupancy = .vacant
    var lines: [LedgerLine] = []
    var communities: [PropertyCommunity] = []

    enum CodingKeys: String, CodingKey {
        case community, scope, units, staff, jobs, ownerContact, ownerStatus, communityOccupancy, lines, communities
    }

    init(community: String, scope: BookScope, units: [PropertyUnit], staff: [PropertyStaff], jobs: [ServiceJob], ownerContact: String, ownerStatus: String, communityOccupancy: Occupancy = .vacant, lines: [LedgerLine] = [], communities: [PropertyCommunity] = []) {
        self.community = community
        self.scope = scope
        self.units = units
        self.staff = staff
        self.jobs = jobs
        self.ownerContact = ownerContact
        self.ownerStatus = ownerStatus
        self.communityOccupancy = communityOccupancy
        self.lines = lines
        self.communities = communities
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        community = try box.decode(String.self, forKey: .community)
        scope = try box.decode(BookScope.self, forKey: .scope)
        units = try box.decode([PropertyUnit].self, forKey: .units)
        staff = try box.decode([PropertyStaff].self, forKey: .staff)
        jobs = try box.decode([ServiceJob].self, forKey: .jobs)
        ownerContact = try box.decodeIfPresent(String.self, forKey: .ownerContact) ?? ""
        ownerStatus = try box.decodeIfPresent(String.self, forKey: .ownerStatus) ?? ""
        communityOccupancy = try box.decodeIfPresent(Occupancy.self, forKey: .communityOccupancy) ?? .vacant
        lines = try box.decodeIfPresent([LedgerLine].self, forKey: .lines) ?? []
        communities = try box.decodeIfPresent([PropertyCommunity].self, forKey: .communities) ?? []
        adoptCommunities()
    }

    static let empty = PropertyBook(
        community: "",
        scope: .units,
        units: [],
        staff: [],
        jobs: [],
        ownerContact: "",
        ownerStatus: ""
    )

    /// Sample book so a new property manager can see the dashboard and finance filled in.
    static let demoCommunityID = "demo-harbour"
    static let lakeID = "demo-lake"
    static let samudraID = "demo-samudra"

    static let demo = PropertyBook(
        community: "Palm Meadows",
        scope: .units,
        units: [
            PropertyUnit(id: "demo-a12", number: "Villa 12", occupancy: .owner, rent: 18000, maintenance: 3200, advance: 54000, pets: false, communityID: demoCommunityID, ownerName: "Ananya Rao", ownerPhone: "9845012212", contractName: "Palm Meadows Villa 12.pdf", covered: ContractWork.allCases.map(\.rawValue), termStart: "2026-01-01", termEnd: "2026-11-30"),
            PropertyUnit(id: "demo-b4", number: "Villa 18", occupancy: .tenant, rent: 15000, maintenance: 1800, advance: 45000, pets: true, communityID: demoCommunityID, ownerName: "Rohan Shetty", ownerPhone: "9845077330", contractName: "Palm Meadows Villa 18.pdf", covered: [ContractWork.plumbing.rawValue, ContractWork.electrical.rawValue, ContractWork.repairs.rawValue], termStart: "2026-04-01", termEnd: "2028-03-31"),
            PropertyUnit(id: "demo-c1", number: "Villa 7", occupancy: .notice, rent: 14000, maintenance: 900, advance: 28000, pets: false, communityID: demoCommunityID, ownerName: "Meera Krishnan", contractName: "Palm Meadows Villa 7.pdf", covered: [ContractWork.ac.rawValue, ContractWork.electrical.rawValue], termStart: "2025-07-01", termEnd: "2026-06-30"),
            PropertyUnit(id: "demo-d7", number: "Villa 21", occupancy: .vacant, rent: 0, maintenance: 2100, advance: 42000, pets: false, communityID: demoCommunityID, ownerName: "Divya Nair", ownerPhone: "9845099001", contractName: "Palm Meadows Villa 21.pdf", covered: [ContractWork.repairs.rawValue], termStart: "2026-02-01"),
            PropertyUnit(id: "demo-l101", number: "A-101", occupancy: .owner, rent: 22000, maintenance: 1500, advance: 66000, pets: false, communityID: lakeID, ownerName: "R. Krishnan", ownerPhone: "9840011001", contractName: "Bay Breeze A-101.pdf", covered: ContractWork.allCases.map(\.rawValue), termStart: "2026-01-01", termEnd: "2026-11-30"),
            PropertyUnit(id: "demo-l204", number: "A-102", occupancy: .tenant, rent: 25000, maintenance: 2000, advance: 50000, pets: true, communityID: lakeID, ownerName: "S. Lakshmi", ownerPhone: "9840011002", contractName: "Bay Breeze A-102.pdf", covered: [ContractWork.plumbing.rawValue, ContractWork.electrical.rawValue], termStart: "2026-02-01", termEnd: "2026-12-31"),
            PropertyUnit(id: "demo-orchard", number: "14", occupancy: .owner, rent: 28000, maintenance: 1600, advance: 84000, pets: true, place: "Indiranagar, Bengaluru", ownerName: "Karthik Menon", ownerPhone: "9841122334", contractName: "Indiranagar 14.pdf", covered: ContractWork.allCases.map(\.rawValue), termStart: "2025-09-01", termEnd: "2026-08-31"),
            PropertyUnit(id: "demo-palm", number: "3", occupancy: .tenant, rent: 12000, maintenance: 700, advance: 24000, pets: false, place: "Kalakshetra Colony, Chennai", ownerName: "V. Natarajan", ownerPhone: "9842211008", contractName: "Kalakshetra 3.pdf", covered: [ContractWork.plumbing.rawValue, ContractWork.repairs.rawValue], termStart: "2026-03-01", termEnd: "2027-02-28"),
            PropertyUnit(id: "demo-samudra-201", number: "A-201", occupancy: .owner, rent: 32000, maintenance: 2500, advance: 96000, pets: false, communityID: samudraID, ownerName: "Kavitha Raman", ownerPhone: "9842214455", contractName: "Sreshta Samudra A-201.pdf", covered: ContractWork.allCases.map(\.rawValue), termStart: "2026-01-01", termEnd: "2027-12-31"),
            PropertyUnit(id: "demo-yacht", number: "Sea Breeze", occupancy: .owner, rent: 0, maintenance: 85000, advance: 500000, pets: false, place: "Yacht, Mumbai", ownerName: "Rohan Kapoor", ownerPhone: "9845017781", contractName: "Sea Breeze.pdf", covered: [ContractWork.electrical.rawValue, ContractWork.repairs.rawValue], termStart: "2026-01-01", termEnd: "2027-12-31"),
            PropertyUnit(id: "demo-jet", number: "VT-TRY", occupancy: .owner, rent: 0, maintenance: 120000, advance: 0, pets: false, place: "Private jet, Bengaluru", ownerName: "Anika Shah", ownerPhone: "9845017782", contractName: "VT-TRY.pdf", covered: [ContractWork.repairs.rawValue], termStart: "2026-03-01", termEnd: "2028-02-29")
        ],
        staff: [
            PropertyStaff(id: "demo-ravi", name: "Ravi", trade: .plumber, customTrade: "", phone: "9840011122"),
            PropertyStaff(id: "demo-imran", name: "Imran", trade: .electrician, customTrade: "", phone: "9840033344")
        ],
        jobs: [
            ServiceJob(id: "demo-job-1", unitID: "demo-a12", title: "Leak under the kitchen sink", done: true, kind: .maintenance, assignees: ["demo-ravi"]),
            ServiceJob(id: "demo-job-2", unitID: "demo-b4", title: "Bedroom door closer", done: true, kind: .maintenance),
            ServiceJob(id: "demo-job-3", unitID: "demo-d7", title: "AC service", done: true, kind: .maintenance, assignees: ["demo-imran"]),
            ServiceJob(id: "demo-job-4", unitID: "demo-c1", title: "Switchboard in the hall", done: false, kind: .maintenance, assignees: ["demo-imran"]),
            ServiceJob(id: "demo-job-5", unitID: "demo-b4", title: "Paint touch-up in the bedroom", done: false, kind: .job),
            ServiceJob(id: "demo-job-6", unitID: "demo-l101", title: "Lobby light", done: true, kind: .maintenance, assignees: ["demo-ravi"]),
            ServiceJob(id: "demo-job-7", unitID: "demo-d7", title: "Gate motor", done: false, kind: .job),
            ServiceJob(id: "demo-job-8", unitID: "demo-orchard", title: "Water tank clean", done: false, kind: .maintenance, assignees: ["demo-ravi", "demo-imran"]),
            ServiceJob(id: "demo-job-9", unitID: "demo-a12", title: "Bathroom renovation", done: false, kind: .job),
            ServiceJob(id: "demo-job-10", unitID: "demo-orchard", title: "Electrical fittings in the living room", done: false, kind: .job),
            ServiceJob(id: "demo-job-yacht", unitID: "demo-yacht", title: "Annual hull inspection", done: false, kind: .maintenance, assignees: ["demo-ravi"]),
            ServiceJob(id: "demo-job-jet", unitID: "demo-jet", title: "Pre-flight inspection", done: false, kind: .maintenance, assignees: ["demo-imran"])
        ],
        ownerContact: "",
        ownerStatus: "",
        lines: PropertyBook.demoLines,
        communities: [
            PropertyCommunity(id: demoCommunityID, name: "Palm Meadows", occupancy: .owner, city: "Bengaluru", area: "Whitefield"),
            PropertyCommunity(id: lakeID, name: "Bay Breeze", occupancy: .tenant, city: "Chennai", area: "Besant Nagar"),
            PropertyCommunity(id: samudraID, name: "Sreshta Samudra", occupancy: .owner, city: "Chennai", area: "Thiruvanmiyur")
        ]
    )

    var withDemo: PropertyBook {
        let named = community.trimmingCharacters(in: .whitespacesAndNewlines)
        if units.isEmpty, jobs.isEmpty {
            var sample = Self.demo
            if !named.isEmpty { sample.community = named }
            return sample
        }
        let sampleBook = !units.isEmpty && units.allSatisfy { $0.id.hasPrefix("demo-") }
        let sampleCommunities = communities.allSatisfy { $0.id.hasPrefix("demo-") || $0.id.hasPrefix("community-") }
        let sampleJobs = jobs.allSatisfy { $0.id.hasPrefix("demo-") }
        if sampleBook, sampleCommunities, sampleJobs {
            if !jobs.contains(where: { $0.kind == .job }) {
                var copy = self
                copy.jobs = Self.demo.jobs
                return copy.filledFromDemo()
            }
            let missing = Self.demo.units.contains { unit in !units.contains { $0.id == unit.id } }
                || Self.demo.communities.contains { item in !communities.contains { $0.id == item.id } }
            if missing || communities.contains(where: { $0.id.hasPrefix("community-") }) {
                var copy = self
                copy.units = Self.demo.units
                copy.communities = Self.demo.communities
                copy.lines = Self.demo.lines
                copy.jobs = Self.demo.jobs
                copy.community = Self.demo.community
                return copy
            }
            return filledFromDemo()
        }
        guard lines.isEmpty, sampleBook else { return adopting }
        var copy = self
        copy.units = Self.demo.units
        copy.lines = Self.demo.lines
        copy.communities = Self.demo.communities
        return copy
    }

    /// Copies the sample owner, contract, and covered work onto matching demo units, and adds sample jobs that are not there yet.
    func filledFromDemo() -> PropertyBook {
        var copy = self
        for sample in Self.demo.units {
            guard let index = copy.units.firstIndex(where: { $0.id == sample.id }) else { continue }
            if copy.units[index].ownerName.isEmpty {
                copy.units[index].ownerName = sample.ownerName
                copy.units[index].ownerPhone = sample.ownerPhone
                copy.units[index].contractName = sample.contractName
                copy.units[index].covered = sample.covered
                copy.units[index].termStart = sample.termStart
                copy.units[index].termEnd = sample.termEnd
            }
        }
        for job in Self.demo.jobs where !copy.jobs.contains(where: { $0.id == job.id }) {
            copy.jobs.append(job)
        }
        if let index = copy.jobs.firstIndex(where: { $0.id == "demo-job-3" && $0.kind == .job }) {
            copy.jobs[index].kind = .maintenance
            if copy.jobs[index].assignees.isEmpty {
                copy.jobs[index].assignees = ["demo-imran"]
            }
        }
        return copy
    }

    /// A saved book that predates communities becomes one community when it has more than one unit.
    private var adopting: PropertyBook {
        var copy = self
        copy.adoptCommunities()
        return copy
    }

    private mutating func adoptCommunities() {
        guard communities.isEmpty else { return }
        let name = community.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        if units.count > 1 {
            let id = "community-" + name.lowercased().filter { $0.isLetter || $0.isNumber }
            let communityID = id.isEmpty ? "community" : id
            communities = [PropertyCommunity(id: communityID, name: name, occupancy: communityOccupancy)]
            for index in units.indices where units[index].communityID == nil && (units[index].place ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                units[index].communityID = communityID
            }
        } else if units.count == 1, (units[0].place ?? "").isEmpty {
            units[0].place = name
        }
    }

    private static var demoLines: [LedgerLine] {
        let rents: [(String, Int)] = [
            ("demo-a12", 18000), ("demo-b4", 15000), ("demo-c1", 14000),
            ("demo-l101", 22000), ("demo-l204", 25000),
            ("demo-palm", 12000), ("demo-orchard", 28000)
        ]
        var lines: [LedgerLine] = []
        for month in 1...11 {
            let day = String(format: "2026-%02d-03", month)
            for (unit, amount) in rents {
                lines.append(LedgerLine(
                    id: "rent-\(unit)-\(month)",
                    unitID: unit,
                    incoming: true,
                    rent: true,
                    title: "Rent",
                    amount: amount,
                    day: day
                ))
            }
        }
        lines.append(LedgerLine(id: "pay-a12", unitID: "demo-a12", incoming: true, rent: false, title: "Owner payment", amount: 8000, day: "2026-11-10"))
        lines.append(LedgerLine(id: "fee-nov", unitID: "", incoming: false, rent: false, title: "Management fee", amount: 2450, day: "2026-11-04"))
        lines.append(LedgerLine(id: "fix-a12", unitID: "demo-a12", incoming: false, rent: false, title: "Maintenance", amount: 3200, day: "2026-11-08"))
        lines.append(LedgerLine(id: "fix-b4", unitID: "demo-b4", incoming: false, rent: false, title: "Maintenance", amount: 1800, day: "2026-11-12"))
        lines.append(LedgerLine(id: "fix-c1", unitID: "demo-c1", incoming: false, rent: false, title: "Maintenance", amount: 900, day: "2026-11-14"))
        lines.append(LedgerLine(id: "fix-d7", unitID: "demo-d7", incoming: false, rent: false, title: "Maintenance", amount: 2100, day: "2026-11-18"))
        lines.append(LedgerLine(id: "fix-l101", unitID: "demo-l101", incoming: false, rent: false, title: "Maintenance", amount: 1500, day: "2026-11-09"))
        lines.append(LedgerLine(id: "fix-orchard", unitID: "demo-orchard", incoming: false, rent: false, title: "Maintenance", amount: 1600, day: "2026-11-16"))
        lines.append(LedgerLine(id: "fix-palm", unitID: "demo-palm", incoming: false, rent: false, title: "Maintenance", amount: 700, day: "2026-11-20"))
        return lines
    }

    var ready: Bool {
        !community.trimmingCharacters(in: .whitespaces).isEmpty
    }

    func units(matching focus: PropertyFocus) -> [PropertyUnit] {
        switch focus {
        case .all:
            return units
        case .community(let id):
            return units.filter { $0.communityID == id }
        case .unit(let id):
            return units.filter { $0.id == id }
        }
    }

    func jobs(matching focus: PropertyFocus) -> [ServiceJob] {
        switch focus {
        case .all:
            return jobs
        case .community(let id):
            let ids = Set(units(matching: .community(id)).map(\.id))
            return jobs.filter { ids.contains($0.unitID) || ($0.unitID.isEmpty && $0.communityID == id) }
        case .unit(let id):
            return jobs.filter { $0.unitID == id }
        }
    }

    func rent(matching focus: PropertyFocus) -> Int {
        units(matching: focus).reduce(0) { $0 + $1.rent }
    }

    func maintenance(matching focus: PropertyFocus) -> Int {
        units(matching: focus).reduce(0) { $0 + $1.maintenance }
    }

    func income(matching focus: PropertyFocus) -> Int {
        rent(matching: focus) - maintenance(matching: focus)
    }

    func lines(unit focus: PropertyFocus, span: BookSpan, incoming: Bool? = nil) -> [LedgerLine] {
        let allowed = unitIDs(in: focus)
        return lines.filter { line in
            guard span.contains(line.day) else { return false }
            if let incoming, line.incoming != incoming { return false }
            guard let allowed else { return true }
            return allowed.contains(line.unitID)
        }
        .sorted { $0.day > $1.day }
    }

    func cash(matching focus: PropertyFocus, span: BookSpan, incoming: Bool) -> Int {
        lines(unit: focus, span: span, incoming: incoming).reduce(0) { $0 + $1.amount }
    }

    func occupied(matching focus: PropertyFocus) -> (filled: Int, total: Int) {
        let list = units(matching: focus)
        let filled = list.filter { $0.occupancy == .owner || $0.occupancy == .tenant }.count
        return (filled, list.count)
    }

    func rentDue(matching focus: PropertyFocus, span: BookSpan) -> Int {
        units(matching: focus)
            .filter { $0.occupancy == .owner || $0.occupancy == .tenant }
            .reduce(0) { $0 + $1.rent * span.months }
    }

    func rentCollected(matching focus: PropertyFocus, span: BookSpan) -> Double {
        let due = rentDue(matching: focus, span: span)
        guard due > 0 else { return 0 }
        let paid = lines(unit: focus, span: span, incoming: true).filter(\.rent).reduce(0) { $0 + $1.amount }
        return min(1, Double(paid) / Double(due))
    }

    func unitNumber(_ id: String) -> String {
        if id.isEmpty { return community.isEmpty ? "Property" : community }
        guard let unit = units.first(where: { $0.id == id }) else { return "Unit" }
        if let communityID = unit.communityID, communities.count > 1,
           let name = communities.first(where: { $0.id == communityID })?.name {
            return "\(name) · \(unit.number)"
        }
        return unitLabel(unit)
    }

    func unitLabel(_ unit: PropertyUnit) -> String {
        if unit.communityID != nil { return unit.number }
        let named = unit.place?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return named.isEmpty ? unit.number : "\(unit.number) · \(named)"
    }

    /// Adds the yacht and the private jet when an existing book was saved before they existed.
    func includingManagedAssets() -> PropertyBook {
        var copy = self
        for unit in Self.demo.units where unit.id == "demo-yacht" || unit.id == "demo-jet" {
            if !copy.units.contains(where: { $0.id == unit.id }) {
                copy.units.append(unit)
            }
        }
        for job in Self.demo.jobs where job.id == "demo-job-yacht" || job.id == "demo-job-jet" {
            if !copy.jobs.contains(where: { $0.id == job.id }) {
                copy.jobs.append(job)
            }
        }
        return copy
    }

    func focusTitle(_ focus: PropertyFocus) -> String {
        switch focus {
        case .all:
            return "All properties"
        case .community(let id):
            return communities.first { $0.id == id }?.name ?? "Community"
        case .unit(let id):
            guard let unit = units.first(where: { $0.id == id }) else { return "Unit" }
            return unitLabel(unit)
        }
    }

    func inviteName(for focus: PropertyFocus) -> String {
        switch focus {
        case .all:
            return communities.first?.name ?? community
        case .community(let id):
            return communities.first { $0.id == id }?.name ?? community
        case .unit(let id):
            guard let unit = units.first(where: { $0.id == id }) else { return community }
            if let communityID = unit.communityID, let name = communities.first(where: { $0.id == communityID })?.name {
                return name
            }
            let named = unit.place?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return named.isEmpty ? community : named
        }
    }

    private func unitIDs(in focus: PropertyFocus) -> Set<String>? {
        switch focus {
        case .all:
            return nil
        case .community(let id):
            return Set(units(matching: .community(id)).map(\.id))
        case .unit(let id):
            return [id]
        }
    }
}

struct PropertyInvite: Codable, Identifiable, Equatable {
    var id: UUID
    var from_id: UUID
    var kind: String
    var contact: String
    var community: String
    var status: String
}

enum PropertyStore {
    private struct BookRow: Codable {
        var user_id: UUID
        var book: PropertyBook
    }

    private struct InviteInsert: Encodable {
        var from_id: UUID
        var kind: String
        var contact: String
        var community: String
    }

    static func local(for user: UUID) -> PropertyBook? {
        guard let data = UserDefaults.standard.data(forKey: key(user)) else { return nil }
        return try? JSONDecoder().decode(PropertyBook.self, from: data)
    }

    static func saveDevice(_ book: PropertyBook) {
        guard let data = try? JSONEncoder().encode(book) else { return }
        UserDefaults.standard.set(data, forKey: deviceKey)
    }

    static func deviceBook() -> PropertyBook? {
        guard let data = UserDefaults.standard.data(forKey: deviceKey) else { return nil }
        return try? JSONDecoder().decode(PropertyBook.self, from: data)
    }

    private static let deviceKey = "property-book-device"

    static func saveLocal(_ book: PropertyBook, user: UUID) {
        guard let data = try? JSONEncoder().encode(book) else { return }
        UserDefaults.standard.set(data, forKey: key(user))
    }

    static func clearLocal(user: UUID) {
        UserDefaults.standard.removeObject(forKey: key(user))
    }

    static func pull() async -> PropertyBook? {
        guard let user = try? await TernedBackend.client.auth.session.user else { return nil }
        do {
            let rows: [BookRow] = try await TernedBackend.client
                .from("property_books")
                .select("user_id,book")
                .eq("user_id", value: user.id.uuidString)
                .limit(1)
                .execute()
                .value
            if let book = rows.first?.book {
                saveLocal(book, user: user.id)
                return book
            }
        } catch {}
        return local(for: user.id)
    }

    static func push(_ book: PropertyBook) async {
        guard let user = try? await TernedBackend.client.auth.session.user else { return }
        saveLocal(book, user: user.id)
        let row = BookRow(user_id: user.id, book: book)
        _ = try? await TernedBackend.client
            .from("property_books")
            .upsert(row, onConflict: "user_id")
            .execute()
    }

    static func invite(kind: String, contact: String, community: String) async throws {
        let user = try await TernedBackend.client.auth.session.user
        let trimmed = contact.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 6 else { return }
        let row = InviteInsert(from_id: user.id, kind: kind, contact: trimmed, community: community)
        try await TernedBackend.client.from("property_invites").insert(row).execute()
    }

    static func mine() async -> [PropertyInvite] {
        guard let user = try? await TernedBackend.client.auth.session.user else { return [] }
        let rows: [PropertyInvite] = (try? await TernedBackend.client
            .from("property_invites")
            .select()
            .eq("from_id", value: user.id.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value) ?? []
        return rows
    }

    static func incoming() async -> [PropertyInvite] {
        (try? await TernedBackend.client
            .from("property_invites")
            .select()
            .eq("status", value: "pending")
            .order("created_at", ascending: false)
            .execute()
            .value) ?? []
    }

    static func find(contact: String) async -> [PropertyInvite] {
        let trimmed = contact.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 6 else { return [] }
        return (try? await TernedBackend.client
            .rpc("find_property_invite", params: ["lookup": trimmed])
            .execute()
            .value) ?? []
    }

    static func approve(_ invite: PropertyInvite) async -> Bool {
        do {
            try await TernedBackend.client
                .rpc("approve_property_invite", params: [
                    "invite_id": invite.id.uuidString,
                    "lookup": invite.contact
                ])
                .execute()
            return true
        } catch {
            return false
        }
    }

    private static func key(_ user: UUID) -> String {
        "property-book-\(user.uuidString.lowercased())"
    }
}

func grouped(_ amount: Int) -> String {
    let format = NumberFormatter()
    format.numberStyle = .decimal
    return format.string(from: NSNumber(value: amount)) ?? "\(amount)"
}
