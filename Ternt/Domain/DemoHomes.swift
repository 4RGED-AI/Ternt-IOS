import Foundation

/// Sample households for the demo, with sign-in turned off. Chennai, Bengaluru, and Dubai.
enum DemoHomes {
    static let portal = PortalState(activeHomeID: "demo-chennai", homes: [chennai, bengaluru, dubai])

    static let desk = WorkerDesk(name: "Lakshmi", kind: "Maid", homes: [chennaiDesk, bengaluruDesk, dubaiDesk])

    static func posts(named community: String) -> [CommunityPost] {
        let name = community.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return requests.map(\.post) }
        return requests.filter { $0.community.caseInsensitiveCompare(name) == .orderedSame }.map(\.post)
    }

    private static let week = [2, 3, 4, 5, 6]

    private static func born(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
    }

    static let family: [FamilyPerson] = [
        FamilyPerson(id: "family-meera", name: "Meera Iyer", relation: "", born: born(1988, 4, 12), primary: true, note: "Blood pressure", care: [
            FamilyCare(id: "care-meera-tablet", title: "Blood pressure tablet", when: "Morning", done: false),
            FamilyCare(id: "care-meera-walk", title: "Walk", when: "Evening", done: false)
        ], female: true, spouseID: "family-karthik", parentIDs: ["family-suresh", "family-revathi"], accessAll: true),
        FamilyPerson(id: "family-karthik", name: "Karthik Iyer", relation: "", born: born(1986, 9, 3), primary: false, note: "", care: [
            FamilyCare(id: "care-karthik-vitamin", title: "Vitamin", when: "Morning", done: false)
        ], female: false, spouseID: "family-meera", parentIDs: ["family-raman", "family-padma"], accessAll: true),
        FamilyPerson(id: "family-arjun", name: "Arjun", relation: "", born: born(2015, 6, 21), primary: false, note: "Asthma", care: [
            FamilyCare(id: "care-arjun-bag", title: "School bag", when: "7:00 AM", done: false),
            FamilyCare(id: "care-arjun-inhaler", title: "Inhaler", when: "Night", done: false)
        ], female: false, parentIDs: ["family-meera", "family-karthik"]),
        FamilyPerson(id: "family-kavya", name: "Kavya", relation: "", born: born(2018, 2, 8), primary: false, note: "Piano on Thursday", care: [
            FamilyCare(id: "care-kavya-bag", title: "School bag", when: "7:00 AM", done: false),
            FamilyCare(id: "care-kavya-piano", title: "Piano", when: "5:00 PM", done: false)
        ], female: true, parentIDs: ["family-meera", "family-karthik"]),
        FamilyPerson(id: "family-revathi", name: "Revathi Iyer", relation: "", born: born(1960, 1, 18), primary: false, female: true, spouseID: "family-suresh"),
        FamilyPerson(id: "family-suresh", name: "Suresh Iyer", relation: "", born: born(1958, 8, 4), primary: false, female: false, spouseID: "family-revathi"),
        FamilyPerson(id: "family-padma", name: "Padma Iyer", relation: "", born: born(1962, 3, 9), primary: false, female: true, spouseID: "family-raman"),
        FamilyPerson(id: "family-raman", name: "Raman Iyer", relation: "", born: born(1959, 11, 27), primary: false, female: false, spouseID: "family-padma")
    ]

    private static func person(_ id: String, _ name: String, _ kind: String, _ hours: String, _ phone: String, _ salary: String, _ days: [Int] = week) -> PortalPerson {
        PortalPerson(id: id, name: name, detail: "\(kind) · \(hours)", phone: phone, salary: salary, incentive: "0", days: days)
    }

    private static func owner(_ id: String) -> PortalPerson {
        PortalPerson(id: id, name: "Meera Iyer", detail: "Female", phone: "+91 98400 10001")
    }

    private static func room(_ id: String, _ name: String, _ people: [String] = []) -> PortalRoom {
        PortalRoom(id: id, name: name, category: RoomCategory.infer(name), people: people)
    }

    private static func chore(_ id: String, _ title: String, _ place: String, _ worker: String, _ kind: String, car: String = "") -> [PortalTask] {
        [
            PortalTask(id: id, title: title, detail: "Daily", review: false, room: car.isEmpty ? place : "", car: car, kind: kind),
            PortalTask(id: "\(id)-w", title: title, detail: "Daily", review: false, room: car.isEmpty ? place : "", worker: worker, car: car, kind: kind)
        ]
    }

    private static let chennai = PortalHome(
        id: "demo-chennai",
        name: "Bay Breeze",
        line: "12A",
        floor: 4,
        area: "Besant Nagar",
        community: "Bay Breeze",
        city: "Chennai",
        rooms: [
            room("chn-kitchen", "Kitchen", ["demo-kamala"]),
            room("chn-living", "Living room", ["demo-lakshmi"]),
            room("chn-master", "Master bedroom", ["demo-lakshmi"]),
            room("chn-kids", "Kids bedroom", ["demo-lakshmi"]),
            room("chn-bath", "Bathroom", ["demo-lakshmi"]),
            room("chn-pooja", "Pooja")
        ],
        cars: [PortalCar(id: "chn-car", model: "Innova Crysta", plate: "TN 07 AB 4412", driver: "demo-murugan")],
        members: [
            PortalMember(id: "chn-meera", name: "Meera Iyer", relation: "Wife", born: born(1988, 4, 12), primary: true),
            PortalMember(id: "chn-karthik", name: "Karthik Iyer", relation: "Husband", born: born(1986, 9, 3)),
            PortalMember(id: "chn-arjun", name: "Arjun", relation: "Son", born: born(2015, 6, 21)),
            PortalMember(id: "chn-kavya", name: "Kavya", relation: "Daughter", born: born(2018, 2, 8))
        ],
        people: [
            owner("you"),
            person("demo-lakshmi", "Lakshmi", "Maid", "8:00 AM–1:00 PM", "+91 98401 22110", "18000"),
            person("demo-kamala", "Kamala", "Cook", "7:00 AM–11:00 AM", "+91 98410 33421", "16000"),
            person("demo-murugan", "Murugan", "Driver", "7:30 AM–7:30 PM", "+91 98400 77812", "22000", [2, 3, 4, 5, 6, 7])
        ],
        tasks: [
            chore("chn-counters", "Wipe the counters", "Kitchen", "Kamala", "Cook"),
            chore("chn-vessels", "Wash the vessels", "Kitchen", "Kamala", "Cook"),
            chore("chn-beds", "Make the beds", "Master bedroom", "Lakshmi", "Maid"),
            chore("chn-kids", "Fold the laundry", "Kids bedroom", "Lakshmi", "Maid"),
            chore("chn-dust", "Dust the living room", "Living room", "Lakshmi", "Maid"),
            chore("chn-bath", "Scrub the bathroom", "Bathroom", "Lakshmi", "Maid"),
            chore("chn-school", "School drop", "Innova Crysta", "Murugan", "Driver", car: "chn-car"),
            chore("chn-market", "Besant Nagar market run", "Innova Crysta", "Murugan", "Driver", car: "chn-car")
        ].flatMap { $0 },
        communityKey: PortalHome.key(community: "Bay Breeze", city: "Chennai"),
        copiesAligned: true,
        finished: [
            TaskFinish(id: "chn-done-1", day: DayKey.today, worker: "Lakshmi", title: "Make the beds", place: "Master bedroom", ok: true),
            TaskFinish(id: "chn-done-2", day: DayKey.today, worker: "Kamala", title: "Wipe the counters", place: "Kitchen", ok: true)
        ],
        groceries: [
            GroceryItem(id: "chn-rice", name: "Ponni rice", aisle: .staples, par: 1, onHand: 1, unit: "10 kg"),
            GroceryItem(id: "chn-dal", name: "Toor dal", aisle: .staples, par: 2, onHand: 1, unit: "kg"),
            GroceryItem(id: "chn-milk", name: "Aavin milk", aisle: .dairy, par: 2, onHand: 1, unit: "L"),
            GroceryItem(id: "chn-curry", name: "Curry leaves", aisle: .produce, par: 1, onHand: 0, unit: "bunch"),
            GroceryItem(id: "chn-oil", name: "Groundnut oil", aisle: .staples, par: 1, onHand: 0, unit: "L")
        ]
    )

    private static let bengaluru = PortalHome(
        id: "demo-bengaluru",
        name: "Raheja Residency",
        line: "4B",
        floor: 9,
        area: "Indiranagar",
        community: "Raheja Residency",
        city: "Bengaluru",
        rooms: [
            room("blr-kitchen", "Kitchen", ["demo-fathima"]),
            room("blr-living", "Living room", ["demo-asha"]),
            room("blr-bed", "Master bedroom", ["demo-asha"]),
            room("blr-study", "Study", ["demo-asha"]),
            room("blr-bath", "Bathroom")
        ],
        cars: [PortalCar(id: "blr-car", model: "Hyundai Creta", plate: "KA 03 MN 2281", driver: "demo-ramesh")],
        members: [PortalMember(id: "blr-meera", name: "Meera Iyer", relation: "Owner")],
        people: [
            owner("you"),
            person("demo-asha", "Asha", "Maid", "8:00 AM–2:00 PM", "+91 98450 11220", "20000"),
            person("demo-fathima", "Fathima", "Cook", "6:30 AM–10:30 AM", "+91 98450 66771", "18000"),
            person("demo-ramesh", "Ramesh", "Driver", "8:00 AM–8:00 PM", "+91 98450 90812", "25000", [2, 3, 4, 5, 6, 7])
        ],
        tasks: [
            chore("blr-counters", "Wipe the counters", "Kitchen", "Fathima", "Cook"),
            chore("blr-vessels", "Wash the vessels", "Kitchen", "Fathima", "Cook"),
            chore("blr-bed", "Make the beds", "Master bedroom", "Asha", "Maid"),
            chore("blr-dust", "Dust the living room", "Living room", "Asha", "Maid"),
            chore("blr-study", "Straighten the study", "Study", "Asha", "Maid"),
            chore("blr-airport", "Airport run", "Hyundai Creta", "Ramesh", "Driver", car: "blr-car")
        ].flatMap { $0 },
        communityKey: PortalHome.key(community: "Raheja Residency", city: "Bengaluru"),
        copiesAligned: true,
        groceries: [
            GroceryItem(id: "blr-rice", name: "Sona masoori", aisle: .staples, par: 1, onHand: 1, unit: "10 kg"),
            GroceryItem(id: "blr-milk", name: "Nandini milk", aisle: .dairy, par: 2, onHand: 0, unit: "L"),
            GroceryItem(id: "blr-filter", name: "Filter coffee", aisle: .staples, par: 1, onHand: 1, unit: "pack"),
            GroceryItem(id: "blr-tomato", name: "Tomatoes", aisle: .produce, par: 1, onHand: 0, unit: "kg")
        ]
    )

    private static let dubai = PortalHome(
        id: "demo-dubai",
        name: "Marina Gate",
        line: "2304",
        floor: 23,
        area: "Dubai Marina",
        community: "Marina Gate",
        city: "Dubai",
        rooms: [
            room("dxb-kitchen", "Kitchen", ["demo-rosa"]),
            room("dxb-living", "Living room", ["demo-rosa"]),
            room("dxb-bed", "Master bedroom", ["demo-rosa"]),
            room("dxb-nursery", "Kids bedroom", ["demo-priya"]),
            room("dxb-bath", "Bathroom")
        ],
        cars: [PortalCar(id: "dxb-car", model: "Nissan Patrol", plate: "A 38421", driver: "demo-abdul")],
        members: [PortalMember(id: "dxb-zara", name: "Zara", relation: "Daughter")],
        people: [
            owner("you"),
            person("demo-rosa", "Rosa", "Maid", "8:00 AM–4:00 PM", "+971 50 441 2201", "2500", [2, 3, 4, 5, 6, 7]),
            person("demo-priya", "Priya", "Nanny", "8:00 AM–6:00 PM", "+971 55 220 1184", "3500"),
            person("demo-abdul", "Abdul", "Driver", "7:00 AM–7:00 PM", "+971 50 778 4410", "4000", [2, 3, 4, 5, 6, 7])
        ],
        tasks: [
            chore("dxb-counters", "Wipe the counters", "Kitchen", "Rosa", "Maid"),
            chore("dxb-beds", "Make the beds", "Master bedroom", "Rosa", "Maid"),
            chore("dxb-living", "Vacuum the living room", "Living room", "Rosa", "Maid"),
            chore("dxb-bag", "Pack the school bag", "Kids bedroom", "Priya", "Nanny"),
            chore("dxb-school", "School run", "Nissan Patrol", "Abdul", "Driver", car: "dxb-car")
        ].flatMap { $0 },
        communityKey: PortalHome.key(community: "Marina Gate", city: "Dubai"),
        copiesAligned: true,
        groceries: [
            GroceryItem(id: "dxb-milk", name: "Milk", aisle: .dairy, par: 2, onHand: 1, unit: "L"),
            GroceryItem(id: "dxb-water", name: "Water", aisle: .staples, par: 2, onHand: 1, unit: "pack"),
            GroceryItem(id: "dxb-dates", name: "Dates", aisle: .produce, par: 1, onHand: 1, unit: "box")
        ]
    )

    private static func cluster(_ id: String, _ title: String, _ tasks: [WorkerTask]) -> WorkerCluster {
        WorkerCluster(id: id, title: title, tasks: tasks)
    }

    private static func job(_ id: String, _ title: String, _ place: String, _ done: Bool) -> WorkerTask {
        WorkerTask(id: id, title: title, detail: "Daily", photo: false, place: place, done: done, shot: "")
    }

    private static let chennaiDesk = WorkerPlace(
        id: "demo-chennai",
        name: "Bay Breeze",
        line: "12A",
        area: "Besant Nagar",
        manager: "Meera Iyer",
        portrait: "",
        community: "Bay Breeze",
        communityKey: PortalHome.key(community: "Bay Breeze", city: "Chennai"),
        rooms: [
            cluster("chn-kitchen", "Kitchen", [job("chn-counters-w", "Wipe the counters", "Kitchen", true), job("chn-vessels-w", "Wash the vessels", "Kitchen", false)]),
            cluster("chn-bed", "Master bedroom", [job("chn-beds-w", "Make the beds", "Master bedroom", true)]),
            cluster("chn-kids", "Kids bedroom", [job("chn-kids-w", "Fold the laundry", "Kids bedroom", false)]),
            cluster("chn-living", "Living room", [job("chn-dust-w", "Dust the living room", "Living room", false)]),
            cluster("chn-bath", "Bathroom", [job("chn-bath-w", "Scrub the bathroom", "Bathroom", false)])
        ],
        cars: []
    )

    private static let bengaluruDesk = WorkerPlace(
        id: "demo-bengaluru",
        name: "Raheja Residency",
        line: "4B",
        area: "Indiranagar",
        manager: "Meera Iyer",
        portrait: "",
        community: "Raheja Residency",
        communityKey: PortalHome.key(community: "Raheja Residency", city: "Bengaluru"),
        rooms: [
            cluster("blr-bed", "Master bedroom", [job("blr-bed-w", "Make the beds", "Master bedroom", false)]),
            cluster("blr-living", "Living room", [job("blr-dust-w", "Dust the living room", "Living room", false)]),
            cluster("blr-study", "Study", [job("blr-study-w", "Straighten the study", "Study", true)])
        ],
        cars: []
    )

    private static let dubaiDesk = WorkerPlace(
        id: "demo-dubai",
        name: "Marina Gate",
        line: "2304",
        area: "Dubai Marina",
        manager: "Meera Iyer",
        portrait: "",
        community: "Marina Gate",
        communityKey: PortalHome.key(community: "Marina Gate", city: "Dubai"),
        rooms: [
            cluster("dxb-kitchen", "Kitchen", [job("dxb-counters-w", "Wipe the counters", "Kitchen", false)]),
            cluster("dxb-bed", "Master bedroom", [job("dxb-beds-w", "Make the beds", "Master bedroom", false)]),
            cluster("dxb-living", "Living room", [job("dxb-living-w", "Vacuum the living room", "Living room", true)])
        ],
        cars: []
    )

    private struct RequestSeed {
        var community: String
        var post: CommunityPost
    }

    private static func request(_ id: Int, _ community: String, _ author: String, _ kind: String, _ hours: String, _ salary: String, _ door: String, _ floor: Int, _ tasks: [(String, String)], day: Int, daysAgo: Int) -> RequestSeed {
        var lines = ["Hours: \(hours)", "Dates: \(oneDay(day))", "Salary: \(salary)", "Door: \(door)", "Floor: \(floor)"]
        for task in tasks {
            lines.append("• \(task.0) — \(task.1)")
        }
        let uuid = UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", id)) ?? UUID()
        let post = CommunityPost(
            id: id,
            authorId: uuid,
            authorName: author,
            kind: kind,
            details: lines.joined(separator: "\n"),
            createdAt: Date().addingTimeInterval(TimeInterval(-daysAgo * 86_400 - 3_600)),
            closedAt: nil
        )
        return RequestSeed(community: community, post: post)
    }

    /// One upcoming work day. A request is a single day, not a range.
    private static func oneDay(_ ahead: Int) -> String {
        let calendar = Calendar(identifier: .gregorian)
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let date = calendar.date(byAdding: .day, value: max(1, ahead), to: calendar.startOfDay(for: Date())) ?? Date()
        return formatter.string(from: date)
    }

    /// One day of a monthly salary, same split the owner uses for a worker.
    private static func dayPay(_ monthly: Int, days: Int = 5) -> Int {
        let monthDays = max(1, Int((Double(days) * 52.0 / 12.0).rounded()))
        return monthly / monthDays
    }

    private static let requests: [RequestSeed] = [
        request(1, "Bay Breeze", "Ananya Rao", "Cook", "7:00 AM–12:00 PM", "₹\(dayPay(22000))", "7C", 3, [("Kitchen", "Cook breakfast"), ("Kitchen", "Cook lunch")], day: 1, daysAgo: 1),
        request(2, "Bay Breeze", "Karthik Subramanian", "Driver", "7:30 AM–9:00 AM", "₹\(dayPay(15000))", "2A", 2, [("Car", "School drop"), ("Car", "School pickup")], day: 2, daysAgo: 0),
        request(3, "Bay Breeze", "Divya Menon", "Maid", "9:00 AM–1:00 PM", "₹\(dayPay(8000))", "15", 6, [("Living room", "Deep clean"), ("Bathroom", "Scrub the bathrooms")], day: 1, daysAgo: 2),
        request(4, "Raheja Residency", "Sneha Reddy", "Nanny", "8:00 AM–6:00 PM", "₹\(dayPay(28000))", "12C", 11, [("Kids bedroom", "School bag"), ("Living room", "After-school play")], day: 1, daysAgo: 1),
        request(5, "Raheja Residency", "Vivek Rao", "Cook", "5:00 PM–9:00 PM", "₹\(dayPay(18000))", "3A", 2, [("Kitchen", "Cook dinner"), ("Kitchen", "Wash the vessels")], day: 3, daysAgo: 0),
        request(6, "Marina Gate", "Fatima Al Hashimi", "Maid", "8:00 AM–1:00 PM", "AED \(dayPay(2500, days: 6))", "1808", 18, [("Living room", "Vacuum"), ("Master bedroom", "Make the beds")], day: 1, daysAgo: 1),
        request(7, "Marina Gate", "Omar Rahman", "Driver", "7:00 AM–7:00 PM", "AED \(dayPay(4000, days: 6))", "902", 9, [("Car", "School run"), ("Car", "Mall of the Emirates")], day: 2, daysAgo: 0),
        request(8, "Marina Gate", "Lena George", "Nanny", "9:00 AM–5:00 PM", "AED \(dayPay(3500, days: 6))", "3204", 32, [("Kids bedroom", "Nap time"), ("Kitchen", "Lunch")], day: 1, daysAgo: 3)
    ]
}
