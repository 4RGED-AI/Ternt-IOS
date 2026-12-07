import PDFKit
import SwiftUI
import UniformTypeIdentifiers

private enum PropertySection: Hashable {
    case board, finance, requests, properties, manage, community
}

struct PropertyManagerView: View {
    @Environment(\.palette) private var palette
    @State private var section: PropertySection = .board
    @State private var focus: PropertyFocus = .all
    @State private var span: BookSpan = .month
    @State private var menu = false
    @State private var ai = false
    @State private var safeBottom: CGFloat = 34
    @State private var setupRequest: SetupRequest?

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch section {
                case .board:
                    PropertyBoard(focus: $focus, span: $span)
                case .finance:
                    PropertyFinance(focus: $focus, span: $span)
                case .requests:
                    RequestList(focus: $focus)
                case .properties:
                    PropertyPlaces(focus: $focus)
                case .manage:
                    PropertyPeople(focus: $focus)
                case .community:
                    ManagerCommunity(focus: $focus)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .dockClearance(DockClearance.overlap(bar: PropertyDock.barHeight, gap: PropertyDock.screenGap, safeBottom: safeBottom))
            ZStack(alignment: .bottom) {
                if menu {
                    Color.black.opacity(0.001)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture { menu = false }
                }
                PropertyDock(section: $section, menu: $menu) {
                    ai = true
                }
                .padding(.horizontal, 12)
                .padding(.bottom, PropertyDock.screenGap - safeBottom)
            }
        }
        .background {
            GeometryReader { geo in
                Color.clear
                    .allowsHitTesting(false)
                    .onAppear { safeBottom = geo.safeAreaInsets.bottom }
                    .onChange(of: geo.safeAreaInsets.bottom) { _, next in safeBottom = next }
            }
            .allowsHitTesting(false)
        }
        .pageSky()
        .environment(\.openPropertySetup) { communityID in
            setupRequest = SetupRequest(communityID: communityID)
        }
        .sheet(isPresented: $ai) {
            AIChatDrawer()
        }
        .sheet(item: $setupRequest) { request in
            PropertySetupChat(communityID: request.communityID) { next in
                focus = next
                section = .properties
            }
        }
    }
}

private struct PropertyDockItem: Identifiable {
    let section: PropertySection
    let label: String
    let symbol: String
    var id: PropertySection { section }
}

private struct PropertyDock: View {
    @Binding var section: PropertySection
    @Binding var menu: Bool
    var openAI: () -> Void
    @Environment(\.palette) private var palette
    @Environment(\.scenePhase) private var scenePhase
    @State private var touched: PropertySection?
    @State private var rowsShown = false
    @State private var pillHeight: CGFloat = PropertyDock.barHeight
    @State private var closeToken = 0
    @State private var barWidth: CGFloat = 0
    @State private var lens: CGFloat = 0
    @State private var dragging = false
    @State private var crossed = 0
    @State private var tick = PropertyDockTick()

    static let barHeight: CGFloat = 56
    static let screenGap: CGFloat = 21

    private let pinned: [PropertyDockItem] = [
        PropertyDockItem(section: .board, label: "Dashboard", symbol: "square.grid.2x2"),
        PropertyDockItem(section: .finance, label: "Finance", symbol: "indianrupeesign"),
        PropertyDockItem(section: .manage, label: "Manage", symbol: "person.2")
    ]

    private let menuItems: [PropertyDockItem] = [
        PropertyDockItem(section: .board, label: "Dashboard", symbol: "square.grid.2x2"),
        PropertyDockItem(section: .finance, label: "Finance", symbol: "indianrupeesign"),
        PropertyDockItem(section: .requests, label: "Requests", symbol: "list.bullet"),
        PropertyDockItem(section: .properties, label: "Properties", symbol: "building.2"),
        PropertyDockItem(section: .manage, label: "Manage", symbol: "person.2"),
        PropertyDockItem(section: .community, label: "Community", symbol: "person.3")
    ]

    private var menuHeight: CGFloat {
        CGFloat(menuItems.count) * 56 + 18
    }

    private var dockMotion: Animation { .easeInOut(duration: 0.32) }
    private var lensSpring: Animation { .spring(response: 0.26, dampingFraction: 0.9) }
    private var restingSlot: CGFloat {
        CGFloat(pinned.firstIndex { $0.section == section } ?? pinned.count)
    }
    private var litSlot: Int { Int(lens.rounded()) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            dockPill
                .frame(maxWidth: .infinity)
            aiButton
        }
    }

    private var dockPill: some View {
        ZStack(alignment: .bottom) {
            DockGlass()
            menuPanel
                .frame(height: menuHeight, alignment: .bottom)
                .opacity(rowsShown ? 1 : 0)
                .allowsHitTesting(rowsShown)
            iconRow
                .opacity(rowsShown ? 0 : 1)
                .allowsHitTesting(!rowsShown)
        }
        .frame(maxWidth: .infinity)
        .frame(height: pillHeight, alignment: .bottom)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(palette == .dark ? 0.35 : 0.08), radius: 12, y: 4)
        .onChange(of: menu) { _, open in
            followMenu(open)
        }
    }

    private var iconRow: some View {
        let slots = CGFloat(pinned.count + 1)
        let slotWidth = barWidth > 0 ? barWidth / slots : 0
        let lensFill = palette == .dark ? Color(white: 0.38) : Color.white
        return ZStack {
            if slotWidth > 0 {
                Capsule()
                    .fill(lensFill)
                    .frame(width: max(0, slotWidth - 6), height: Self.barHeight - 8)
                    .shadow(color: .black.opacity(palette == .dark ? 0.5 : 0.18), radius: 8, y: 2)
                    .offset(x: (lens + 0.5) * slotWidth - barWidth / 2)
                    .allowsHitTesting(false)
            }
            HStack(spacing: 0) {
                ForEach(Array(pinned.enumerated()), id: \.element.id) { index, item in
                    let on = litSlot == index
                    Image(systemName: item.symbol)
                        .font(.system(size: 22, weight: .semibold))
                        .symbolVariant(on ? .fill : .none)
                        .contentTransition(.symbolEffect(.replace))
                        .foregroundStyle(on ? palette.ink : palette.tertiary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityLabel(item.label)
                        .accessibilityAddTraits(on ? .isSelected : [])
                        .accessibilityAction { settle(on: index) }
                }
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 18, weight: .semibold))
                    .contentTransition(.identity)
                    .foregroundStyle(litSlot == pinned.count ? palette.ink : palette.tertiary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("More")
                    .accessibilityAction {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        openMenu()
                    }
            }
        }
        .frame(height: Self.barHeight)
        .frame(maxWidth: .infinity)
        .background {
            GeometryReader { geo in
                Color.clear
                    .onAppear { setBarWidth(geo.size.width) }
                    .onChange(of: geo.size.width) { _, next in setBarWidth(next) }
                    .onChange(of: scenePhase) { _, phase in
                        guard phase == .active else { return }
                        setBarWidth(geo.size.width)
                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            lens = restingSlot
                            crossed = Int(restingSlot.rounded())
                        }
                    }
            }
            .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onAppear {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                lens = restingSlot
                crossed = Int(restingSlot.rounded())
            }
        }
        .onChange(of: section) { _, _ in
            guard !dragging else { return }
            let target = restingSlot
            guard abs(lens - target) > 0.01 else { return }
            withAnimation(lensSpring) { lens = target }
        }
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { value in
                    guard barWidth > 1 else { return }
                    let travel = hypot(value.translation.width, value.translation.height)
                    guard travel > 3 else { return }
                    dragging = true
                    let width = barWidth / slots
                    let next = min(slots - 1, max(0, value.location.x / width - 0.5))
                    let slot = Int(next.rounded())
                    if slot != crossed {
                        crossed = slot
                        tick.moved()
                    }
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) { lens = next }
                }
                .onEnded { value in
                    guard barWidth > 1 else { return }
                    dragging = false
                    let next = slotIndex(at: value.location.x, width: barWidth)
                    settle(on: next)
                }
        )
    }

    private func setBarWidth(_ next: CGFloat) {
        guard next > 0, abs(next - barWidth) > 0.5 else { return }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { barWidth = next }
    }

    private var menuPanel: some View {
        let highlight = touched ?? section
        let highlightIndex = menuItems.firstIndex { $0.section == highlight } ?? 0
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(menuItems) { item in
                let selected = item.section == highlight
                HStack(spacing: 14) {
                    Image(systemName: item.symbol)
                        .font(.body.weight(selected ? .semibold : .regular))
                        .symbolVariant(selected ? .fill : .none)
                        .contentTransition(.identity)
                        .frame(width: 24)
                    Text(item.label)
                        .font(.body.weight(selected ? .semibold : .regular))
                    Spacer(minLength: 0)
                }
                .foregroundStyle(selected ? palette.ink : palette.secondary)
                .padding(.leading, 22)
                .padding(.trailing, 16)
                .frame(height: 50)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 3)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityAction { choose(item.section) }
            }
        }
        .background(alignment: .top) {
            Capsule()
                .fill(palette == .dark ? Color(white: 0.38) : Color.white)
                .shadow(color: .black.opacity(palette == .dark ? 0.45 : 0.12), radius: 6, y: 1)
                .frame(height: 50)
                .padding(.horizontal, 4)
                .offset(y: CGFloat(highlightIndex) * 56 + 3)
                .allowsHitTesting(false)
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 8)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { value in
                    let next = menuItems[rowIndex(at: value.location.y)].section
                    guard next != touched else { return }
                    tick.moved()
                    withAnimation(.easeOut(duration: 0.14)) {
                        touched = next
                    }
                }
                .onEnded { value in
                    let next = menuItems[rowIndex(at: value.location.y)].section
                    touched = nil
                    choose(next)
                }
        )
    }

    private func rowIndex(at y: CGFloat) -> Int {
        let index = Int((y - 6) / 56)
        return min(max(index, 0), menuItems.count - 1)
    }

    private func slotIndex(at x: CGFloat, width: CGFloat) -> Int {
        let slots = pinned.count + 1
        guard width > 0 else { return 0 }
        let index = Int(x / (width / CGFloat(slots)))
        return min(max(index, 0), slots - 1)
    }

    private var aiButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            menu = false
            openAI()
        } label: {
            Image(systemName: "sparkles")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(palette.ink)
                .frame(width: Self.barHeight, height: Self.barHeight)
                .background { Circle().fill(Color.white.opacity(0.001)) }
                .contentShape(Circle())
                .glassEffect(.regular, in: .circle)
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
        .environment(\.colorScheme, palette == .dark ? .dark : .light)
        .accessibilityLabel("AI")
    }

    private func openMenu() {
        tick.prepare()
        var transaction = Transaction(animation: nil)
        withTransaction(transaction) {
            rowsShown = true
            menu = true
        }
    }

    private func followMenu(_ open: Bool) {
        if open {
            closeToken += 1
            rowsShown = true
            tick.prepare()
            withAnimation(dockMotion) { pillHeight = menuHeight }
        } else {
            touched = nil
            closeToken += 1
            let token = closeToken
            withAnimation(dockMotion) {
                pillHeight = Self.barHeight
            } completion: {
                guard token == closeToken, !menu else { return }
                rowsShown = false
            }
        }
    }

    private func settle(on next: Int) {
        let slots = pinned.count + 1
        let target = CGFloat(min(max(next, 0), slots - 1))
        withAnimation(lensSpring) { lens = target }
        crossed = Int(target)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if next < pinned.count {
            section = pinned[next].section
        } else {
            openMenu()
        }
    }

    private func choose(_ next: PropertySection) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        touched = nil
        section = next
        menu = false
    }
}

private final class PropertyDockTick {
    let selection = UISelectionFeedbackGenerator()
    let impact = UIImpactFeedbackGenerator(style: .light)

    func prepare() {
        selection.prepare()
        impact.prepare()
    }

    func moved() {
        selection.selectionChanged()
        impact.impactOccurred(intensity: 0.9)
        prepare()
    }
}

private struct PropertyBoard: View {
    @Binding var focus: PropertyFocus
    @Binding var span: BookSpan
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var profile = false
    @State private var statement = false

    var body: some View {
        let book = app.propertyBook
        let jobs = book.jobs(matching: focus)
        let raised = jobs.count
        let done = jobs.filter(\.done).count
        let pending = raised - done
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    OwnerInviteBanner()
                    VStack(spacing: 16) {
                    HStack(alignment: .top, spacing: 8) {
                        ring("Raised", progress: raised == 0 ? 0 : 1)
                        ring("Done", progress: raised == 0 ? 0 : Double(done) / Double(raised))
                        ring("Pending", progress: raised == 0 ? 0 : Double(pending) / Double(raised))
                    }
                    HStack(spacing: 8) {
                        moneyCard("Cash in", book.cash(matching: focus, span: span, incoming: true), OwnerMoneyInk.gain)
                        moneyCard("Cash out", book.cash(matching: focus, span: span, incoming: false), OwnerMoneyInk.loss)
                        moneyCard("Net", book.cash(matching: focus, span: span, incoming: true) - book.cash(matching: focus, span: span, incoming: false), palette.ink)
                    }
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        statement = true
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Owner statement")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.ink)
                                Text(span.title)
                                    .font(.caption)
                                    .foregroundStyle(palette.secondary)
                            }
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.tertiary)
                        }
                        .padding(16)
                        .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    recentMoney(book)
                    }
                    .padding(.horizontal, 22)
                }
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .pageSky()
            .safeAreaBar(edge: .top, spacing: 0) {
                NorthernWord(size: 14.3, tracking: 2.4)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    PropertySwitcher(focus: $focus)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        profile = true
                    } label: {
                        Group {
                            if let photo = app.photo {
                                Image(uiImage: photo)
                                    .renderingMode(.original)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(palette.ink)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(palette.fill)
                            }
                        }
                        .frame(width: 44, height: 44)
                        .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Profile")
                }
                .sharedBackgroundVisibility(.hidden)
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
            .sheet(isPresented: $profile) {
                ProfileSheet()
            }
            .sheet(isPresented: $statement) {
                StatementSheet(focus: focus, span: span)
            }
        }
    }

    private func moneyCard(_ title: String, _ amount: Int, _ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(palette.secondary)
            Text(OwnerMoneyInk.rupee(abs(amount)))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func recentMoney(_ book: PropertyBook) -> some View {
        let rows = (book.lines(unit: focus, span: span, incoming: true) + book.lines(unit: focus, span: span, incoming: false))
            .sorted { $0.day > $1.day }
        return VStack(alignment: .leading, spacing: 8) {
            Text("Recent money")
                .font(.headline)
                .foregroundStyle(palette.ink)
            if rows.isEmpty {
                Text("Nothing in this period.")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(rows.prefix(6))) { line in
                        LedgerRow(line: line)
                        if line.id != rows.prefix(6).last?.id {
                            Rectangle().fill(palette.line).frame(height: 1).padding(.leading, 56)
                        }
                    }
                }
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
        }
    }

    private func ring(_ title: String, progress: Double) -> some View {
        VStack(spacing: 8) {
            AuroraRing(progress: progress, diameter: 92, line: 9, font: 16)
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(palette.ink)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct RequestList: View {
    @Binding var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var query = ""
    @State private var assigning: WorkRef?
    @State private var posting = false
    @FocusState private var searchFocused: Bool

    private var jobs: [ServiceJob] {
        let rows = app.propertyBook.jobs(matching: focus)
        let needle = query.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return rows }
        return rows.filter {
            $0.title.localizedStandardContains(needle) || jobPlace($0).localizedStandardContains(needle)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchField
                ScrollView {
                    VStack(spacing: 12) {
                        if app.propertyBook.jobs(matching: focus).isEmpty {
                            emptyNote("Nothing from workers yet.")
                        } else if jobs.isEmpty {
                            emptyNote("Nothing matches.")
                        } else {
                            requestGroup("Maintenance", jobs.filter { $0.kind == .maintenance })
                            requestGroup("Job postings", jobs.filter { $0.kind == .job })
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
                .pageSky()
            }
            .pageSky()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    PropertySwitcher(focus: $focus)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Post") { posting = true }
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
            .sheet(item: $assigning) { work in
                AssignMaintenance(jobID: work.id)
            }
            .sheet(isPresented: $posting) {
                JobPostSheet(focus: focus)
            }
        }
    }

    @ViewBuilder
    private func requestGroup(_ title: String, _ rows: [ServiceJob]) -> some View {
        if !rows.isEmpty {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(palette.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(rows) { job in
                requestRow(job)
            }
        }
    }

    private func requestRow(_ job: ServiceJob) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(job.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(2)
                Text(requestDetail(job))
                    .font(.caption)
                    .foregroundStyle(palette.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if job.kind == .maintenance {
                Button {
                    toggle(job)
                } label: {
                    Image(systemName: job.done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(job.done ? palette.ink : palette.tertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(job.done ? "Done" : "Mark done")
            }
            Menu {
                Button("Maintenance") { file(job, .maintenance) }
                Button("Job posting") { file(job, .job) }
                if job.kind == .maintenance {
                    Button("Assign") { assigning = WorkRef(id: job.id) }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(palette.secondary)
                    .frame(width: 32, height: 32)
            }
            .accessibilityLabel("File this request")
        }
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func requestDetail(_ job: ServiceJob) -> String {
        let place = jobPlace(job)
        if job.kind == .job {
            let names = job.assignees.compactMap { id in
                app.propertyBook.staff.first { $0.id == id }?.name
            }
            let who = names.isEmpty ? "Open posting" : "Taken by \(names.joined(separator: ", "))"
            return "\(place) · \(who)"
        }
        if job.done { return "\(place) · Done" }
        if job.assignees.isEmpty { return "\(place) · Needs a worker" }
        let names = job.assignees.compactMap { id in app.propertyBook.staff.first { $0.id == id }?.name }
        return "\(place) · \(names.joined(separator: ", "))"
    }

    private func file(_ job: ServiceJob, _ kind: ServiceKind) {
        var book = app.propertyBook
        guard let index = book.jobs.firstIndex(where: { $0.id == job.id }) else { return }
        book.jobs[index].kind = kind
        if kind == .job { book.jobs[index].assignees = [] }
        app.saveProperty(book)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.medium))
                .foregroundStyle(palette.secondary)
            TextField("Search", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($searchFocused)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(palette.tertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(palette.fill, in: Capsule())
        .padding(.horizontal, 22)
        .padding(.vertical, 8)
        .contentShape(Capsule())
        .onTapGesture { searchFocused = true }
    }

    private func emptyNote(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(palette.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 12)
    }

    private func jobPlace(_ job: ServiceJob) -> String {
        if !job.unitID.isEmpty { return unitName(job.unitID) }
        if let id = job.communityID, let name = app.propertyBook.communities.first(where: { $0.id == id })?.name {
            return name
        }
        return "All units"
    }

    private func unitName(_ id: String) -> String {
        if id.isEmpty { return "All units" }
        guard let unit = app.propertyBook.units.first(where: { $0.id == id }) else { return "Unit" }
        return app.propertyBook.unitLabel(unit)
    }

    private func toggle(_ job: ServiceJob) {
        var book = app.propertyBook
        guard let index = book.jobs.firstIndex(where: { $0.id == job.id }) else { return }
        book.jobs[index].done.toggle()
        app.saveProperty(book)
    }
}

private struct PropertyFinance: View {
    @Binding var focus: PropertyFocus
    @Binding var span: BookSpan
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var pane = "Movements"

    var body: some View {
        let book = app.propertyBook
        let shown = book.units(matching: focus)
        let rows = (book.lines(unit: focus, span: span, incoming: true) + book.lines(unit: focus, span: span, incoming: false))
            .sorted { $0.day > $1.day }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        moneyCard("Cash in", book.cash(matching: focus, span: span, incoming: true), OwnerMoneyInk.gain)
                        moneyCard("Cash out", book.cash(matching: focus, span: span, incoming: false), OwnerMoneyInk.loss)
                        moneyCard("Net", book.cash(matching: focus, span: span, incoming: true) - book.cash(matching: focus, span: span, incoming: false), palette.ink)
                    }
                    HStack(spacing: 6) {
                        ForEach(["Movements", "Units"], id: \.self) { name in
                            Button {
                                pane = name
                            } label: {
                                Text(name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(pane == name ? palette.onInverse : palette.secondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(pane == name ? palette.inverse : Color.clear, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(palette.surface, in: Capsule())
                    if pane == "Movements" {
                        if rows.isEmpty {
                            Text("Nothing in this period.")
                                .font(.subheadline)
                                .foregroundStyle(palette.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        } else {
                            VStack(spacing: 0) {
                                ForEach(rows) { line in
                                    LedgerRow(line: line)
                                    if line.id != rows.last?.id {
                                        Rectangle().fill(palette.line).frame(height: 1).padding(.leading, 56)
                                    }
                                }
                            }
                            .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        }
                    } else if shown.isEmpty {
                        Text("Add properties in Properties to record rent and maintenance.")
                            .font(.subheadline)
                            .foregroundStyle(palette.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    } else {
                        ForEach(shown) { unit in
                            VStack(alignment: .leading, spacing: 12) {
                                Text(book.unitLabel(unit))
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(palette.ink)
                                if case .all = focus, let communityID = unit.communityID,
                                   let name = book.communities.first(where: { $0.id == communityID })?.name {
                                    Text(name)
                                        .font(.subheadline)
                                        .foregroundStyle(palette.secondary)
                                }
                                Text(unit.occupancy.rawValue)
                                    .font(.subheadline)
                                    .foregroundStyle(palette.secondary)
                                MoneyEntry(title: "Monthly rent", amount: unit.rent) { next in
                                    update(unit.id, rent: next, maintenance: nil)
                                }
                                MoneyEntry(title: "Maintenance", amount: unit.maintenance) { next in
                                    update(unit.id, rent: nil, maintenance: next)
                                }
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        }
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
                ToolbarItem(placement: .topBarLeading) {
                    PropertySwitcher(focus: $focus)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    SpanSwitcher(span: $span)
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
        }
    }

    private func moneyCard(_ title: String, _ amount: Int, _ ink: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(palette.secondary)
            Text(OwnerMoneyInk.rupee(abs(amount)))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func update(_ id: String, rent: Int?, maintenance: Int?) {
        var book = app.propertyBook
        guard let index = book.units.firstIndex(where: { $0.id == id }) else { return }
        if let rent { book.units[index].rent = rent }
        if let maintenance { book.units[index].maintenance = maintenance }
        app.saveProperty(book)
    }
}

private struct PropertyManage: View {
    @Binding var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var addingUnit = false
    @State private var addingCommunity = false
    @State private var inviting = false
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var units: [PropertyUnit] {
        let rows = app.propertyBook.units(matching: focus)
        let needle = query.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return rows }
        return rows.filter {
            $0.number.localizedStandardContains(needle)
                || $0.occupancy.rawValue.localizedStandardContains(needle)
                || ($0.place ?? "").localizedStandardContains(needle)
                || communityName($0).localizedStandardContains(needle)
        }
    }

    private struct ManageGroup: Identifiable {
        var id: String
        var title: String
        var community: PropertyCommunity?
        var units: [PropertyUnit]
    }

    private var groups: [ManageGroup] {
        let book = app.propertyBook
        let needle = query.trimmingCharacters(in: .whitespaces)
        switch focus {
        case .unit:
            return [ManageGroup(id: "unit", title: "", community: nil, units: units)]
        case .community(let id):
            let community = book.communities.first { $0.id == id }
            return [ManageGroup(id: id, title: "", community: community, units: units)]
        case .all:
            var result: [ManageGroup] = []
            for community in book.communities {
                let members = units.filter { $0.communityID == community.id }
                let named = community.name.localizedStandardContains(needle)
                if !needle.isEmpty, members.isEmpty, !named { continue }
                result.append(ManageGroup(id: community.id, title: "", community: community, units: members))
            }
            let alone = units.filter { $0.communityID == nil }
            if !alone.isEmpty {
                result.append(ManageGroup(
                    id: "alone",
                    title: book.communities.isEmpty ? "" : "Individual units",
                    community: nil,
                    units: alone
                ))
            }
            return result
        }
    }

    private var prefilledCommunity: String? {
        switch focus {
        case .community(let id):
            return id
        case .unit(let id):
            return app.propertyBook.units.first { $0.id == id }?.communityID
        case .all:
            return nil
        }
    }

    private func communityName(_ unit: PropertyUnit) -> String {
        guard let id = unit.communityID else { return "" }
        return app.propertyBook.communities.first { $0.id == id }?.name ?? ""
    }

    private func communityRow(_ community: PropertyCommunity) -> some View {
        Menu {
            ForEach(Occupancy.allCases) { status in
                Button(status.rawValue) { setCommunityOccupancy(community.id, status) }
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(community.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.ink)
                    Text(community.occupancy.rawValue)
                        .font(.caption)
                        .foregroundStyle(palette.tertiary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.tertiary)
            }
            .padding(16)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    var body: some View {
        let book = app.propertyBook
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.body.weight(.medium))
                        .foregroundStyle(palette.secondary)
                    TextField("Search", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($searchFocused)
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(palette.tertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear")
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 40)
                .background(palette.fill, in: Capsule())
                .padding(.horizontal, 22)
                .padding(.vertical, 8)
                .contentShape(Capsule())
                .onTapGesture { searchFocused = true }
                ScrollView {
                    VStack(spacing: 12) {
                        if groups.isEmpty {
                            Text(query.isEmpty ? "No units yet." : "Nothing matches.")
                                .font(.body)
                                .foregroundStyle(palette.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.top, 12)
                        }
                        ForEach(groups) { group in
                            if let community = group.community {
                                communityRow(community)
                            } else if !group.title.isEmpty {
                                Text(group.title)
                                    .font(.caption)
                                    .foregroundStyle(palette.tertiary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 4)
                            }
                            ForEach(group.units) { unit in
                                Menu {
                                    ForEach(Occupancy.allCases) { status in
                                        Button(status.rawValue) { setOccupancy(unit.id, status) }
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(book.unitLabel(unit))
                                                .font(.body.weight(.semibold))
                                                .foregroundStyle(palette.ink)
                                            Text(unit.occupancy.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(palette.tertiary)
                                        }
                                        Spacer(minLength: 8)
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(palette.tertiary)
                                    }
                                    .padding(16)
                                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
                .pageSky()
            }
            .pageSky()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    PropertySwitcher(focus: $focus)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Community", systemImage: "plus") { addingCommunity = true }
                        Button("Unit", systemImage: "plus") { addingUnit = true }
                        Button("Invite owner", systemImage: "envelope") { inviting = true }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add")
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
            .sheet(isPresented: $addingCommunity) { CommunityComposer() }
            .sheet(isPresented: $addingUnit) { UnitComposer(communityID: prefilledCommunity) }
            .sheet(isPresented: $inviting) { OwnerInviteSheet(focus: focus) }
            .task { await refreshInvite() }
        }
    }

    private func setCommunityOccupancy(_ id: String, _ status: Occupancy) {
        var book = app.propertyBook
        guard let index = book.communities.firstIndex(where: { $0.id == id }) else { return }
        book.communities[index].occupancy = status
        app.saveProperty(book)
    }

    private func setOccupancy(_ id: String, _ status: Occupancy) {
        var book = app.propertyBook
        guard let index = book.units.firstIndex(where: { $0.id == id }) else { return }
        book.units[index].occupancy = status
        app.saveProperty(book)
    }

    private func refreshInvite() async {
        let rows = await PropertyStore.mine().filter { $0.kind == "invite_owner" }
        guard let latest = rows.first else { return }
        var book = app.propertyBook
        book.ownerContact = latest.contact
        book.ownerStatus = latest.status
        if book != app.propertyBook { app.saveProperty(book) }
    }
}

private struct OwnerInviteSheet: View {
    var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var contact = ""
    @State private var notice = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("They approve from their account.")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
                TextField("Email or phone", text: $contact)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .ternField()
                if !notice.isEmpty {
                    Text(notice)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                }
                Spacer()
            }
            .padding(22)
            .background(palette.canvas)
            .navigationTitle("Invite owner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Send") { send() }
                        .disabled(contact.trimmingCharacters(in: .whitespacesAndNewlines).count < 6)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func send() {
        let typed = contact.trimmingCharacters(in: .whitespacesAndNewlines)
        guard typed.count >= 6 else { return }
        Task {
            do {
                try await PropertyStore.invite(kind: "invite_owner", contact: typed, community: app.propertyBook.inviteName(for: focus))
                var book = app.propertyBook
                book.ownerContact = typed
                book.ownerStatus = "pending"
                app.saveProperty(book)
                dismiss()
            } catch {
                notice = "Couldn't send the invite. Check the connection and try again."
            }
        }
    }
}

private struct MoneyEntry: View {
    var title: String
    var amount: Int
    var commit: (Int) -> Void
    @Environment(\.palette) private var palette
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(palette.tertiary)
            TextField("0", text: $text)
                .keyboardType(.numberPad)
                .font(.body.weight(.medium))
                .focused($focused)
                .ternField()
        }
        .onAppear { text = amount == 0 ? "" : "\(amount)" }
        .onChange(of: focused) { _, on in
            guard !on else { return }
            commit(Int(text.filter(\.isNumber)) ?? 0)
        }
    }
}

private struct SpanSwitcher: View {
    @Binding var span: BookSpan
    @Environment(\.palette) private var palette

    var body: some View {
        Menu {
            Picker("Date", selection: $span) {
                ForEach(BookSpan.allCases) { item in
                    Text(item.short).tag(item)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(span.short)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(palette.ink)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(span.title)
    }
}

private struct LedgerRow: View {
    var line: LedgerLine
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette

    var body: some View {
        let tint = line.incoming ? OwnerMoneyInk.gain : OwnerMoneyInk.loss
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: line.incoming ? "arrow.down" : "arrow.up")
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.16), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(line.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                Text("\(app.propertyBook.unitNumber(line.unitID)) · \(shown)")
                    .font(.caption)
                    .foregroundStyle(palette.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(OwnerMoneyInk.signed(line.incoming ? line.amount : -line.amount))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                Text(line.rent ? "Rent" : "Fee")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.secondary)
            }
        }
        .padding(14)
    }

    private var shown: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: line.day) else { return line.day }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}

private struct StatementSheet: View {
    var focus: PropertyFocus
    var span: BookSpan
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let book = app.propertyBook
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(span.title)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                    VStack(spacing: 0) {
                        row("Cash in", book.cash(matching: focus, span: span, incoming: true))
                        row("Cash out", book.cash(matching: focus, span: span, incoming: false))
                        row("Contributions", 0)
                        row("Disbursements", book.cash(matching: focus, span: span, incoming: true) - book.cash(matching: focus, span: span, incoming: false))
                    }
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    Text("Cash in")
                        .font(.headline)
                        .foregroundStyle(palette.ink)
                    VStack(spacing: 0) {
                        ForEach(book.lines(unit: focus, span: span, incoming: true)) { line in
                            LedgerRow(line: line)
                        }
                    }
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    Text("Cash out")
                        .font(.headline)
                        .foregroundStyle(palette.ink)
                    VStack(spacing: 0) {
                        ForEach(book.lines(unit: focus, span: span, incoming: false)) { line in
                            LedgerRow(line: line)
                        }
                    }
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .padding(22)
            }
            .background(palette.canvas)
            .navigationTitle("Statement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func row(_ title: String, _ amount: Int) -> some View {
        HStack {
            Text(title).foregroundStyle(palette.secondary)
            Spacer()
            Text(grouped(amount))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(palette.ink)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
    }
}


private struct OpenPropertySetupKey: EnvironmentKey {
    static let defaultValue: (String?) -> Void = { _ in }
}

extension EnvironmentValues {
    var openPropertySetup: (String?) -> Void {
        get { self[OpenPropertySetupKey.self] }
        set { self[OpenPropertySetupKey.self] = newValue }
    }
}

private struct PropertySwitcher: View {
    @Binding var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.openPropertySetup) private var openPropertySetup

    var body: some View {
        let book = app.propertyBook
        let alone = book.units.filter { $0.communityID == nil }
        Menu {
            choice("All properties", selected: focus == .all) { focus = .all }
            ForEach(book.communities) { community in
                Menu {
                    choice("All", selected: focus == .community(community.id)) {
                        focus = .community(community.id)
                    }
                    ForEach(book.units.filter { $0.communityID == community.id }) { unit in
                        choice(unit.number, selected: focus == .unit(unit.id)) {
                            focus = .unit(unit.id)
                        }
                    }
                } label: {
                    Text(Self.menuLine(community.name))
                }
            }
            ForEach(alone) { unit in
                choice(book.unitLabel(unit), selected: focus == .unit(unit.id)) {
                    focus = .unit(unit.id)
                }
            }
            Divider()
            Button("Add", systemImage: "plus") {
                DispatchQueue.main.async { openPropertySetup(nil) }
            }
        } label: {
            HStack(spacing: 4) {
                Text(book.focusTitle(focus))
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(palette.ink)
            .frame(maxWidth: 120, alignment: .leading)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Properties")
    }

    private func choice(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            if selected {
                Label(Self.menuLine(title), systemImage: "checkmark")
            } else {
                Text(Self.menuLine(title))
            }
        }
    }

    private static func menuLine(_ name: String) -> String {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let shown = title.isEmpty ? "All properties" : title
        return shown.map(String.init).joined(separator: "\u{2060}")
    }
}

private struct RequestComposer: View {
    var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var chosen: String = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                TextField("What needs doing?", text: $title)
                    .ternField()
                if !app.propertyBook.units.isEmpty {
                    Menu {
                        Button("All units") { chosen = "" }
                        ForEach(app.propertyBook.units(matching: focus)) { unit in
                            Button(app.propertyBook.unitLabel(unit)) { chosen = unit.id }
                        }
                    } label: {
                        HStack {
                            Text(chosenTitle)
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(palette.ink)
                        .ternField()
                    }
                }
                Spacer()
            }
            .padding(22)
            .background(palette.canvas)
            .navigationTitle("Request")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear {
            if case .unit(let id) = focus { chosen = id }
        }
    }

    private var chosenTitle: String {
        if chosen.isEmpty { return "All units" }
        return app.propertyBook.units.first { $0.id == chosen }.map { app.propertyBook.unitLabel($0) } ?? "Unit"
    }

    private func save() {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        var book = app.propertyBook
        let unit = book.units.first { $0.id == chosen }
        let communityID: String? = {
            if let unit { return unit.communityID }
            if case .community(let id) = focus { return id }
            return nil
        }()
        book.jobs.insert(ServiceJob(
            id: UUID().uuidString,
            unitID: chosen,
            title: name,
            done: false,
            communityID: communityID
        ), at: 0)
        app.saveProperty(book)
        dismiss()
    }
}

private struct ManagerCommunity: View {
    @Binding var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var posts: [CommunityPost] = []
    @State private var opened: CommunityPost?
    @State private var loading = false

    private var names: [String] {
        let book = app.propertyBook
        switch focus {
        case .all:
            let named = book.communities.map(\.name).filter { !$0.isEmpty }
            if !named.isEmpty { return named }
            return book.community.isEmpty ? [] : [book.community]
        case .community(let id):
            guard let name = book.communities.first(where: { $0.id == id })?.name, !name.isEmpty else { return [] }
            return [name]
        case .unit(let id):
            guard let unit = book.units.first(where: { $0.id == id }) else { return [] }
            if let communityID = unit.communityID,
               let name = book.communities.first(where: { $0.id == communityID })?.name, !name.isEmpty {
                return [name]
            }
            let place = unit.place?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return place.isEmpty ? [] : [place]
        }
    }

    private var emptyTitle: String {
        if names.count == 1, let name = names.first {
            return "No requests in \(name) yet."
        }
        return "No requests yet."
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if loading, posts.isEmpty {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                            .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    } else if posts.isEmpty {
                        Text(emptyTitle)
                            .font(.body)
                            .foregroundStyle(palette.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    } else {
                        ForEach(posts) { post in
                            RequestCard(post: post, mine: post.authorId == app.me) {
                                opened = post
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .refreshable { await load() }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .pageSky()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    PropertySwitcher(focus: $focus)
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
            .sheet(item: $opened) { post in
                RequestDrawer(post: post, mine: post.authorId == app.me) {
                    opened = nil
                    app.closePost(post)
                }
            }
            .task(id: focus) { await load() }
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        if app.me == nil { app.me = await CommunityBoard.me() }
        var rows: [CommunityPost] = []
        for name in names {
            if let found = try? await CommunityBoard.posts(named: name) {
                rows.append(contentsOf: found)
            }
        }
        var seen = Set<Int>()
        posts = rows.filter { seen.insert($0.id).inserted }
            .sorted { $0.createdAt > $1.createdAt }
    }
}

private struct PropertyPeople: View {
    @Binding var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var addingWorker = false
    @State private var flightContent = CGRect.zero
    @State private var flightHeader = CGRect.zero
    @State private var flightHost = CGRect.zero
    @State private var flightRestY: CGFloat = 0
    @State private var scrolled: CGFloat = 0

    private var people: [PropertyStaff] {
        app.propertyBook.staff
            .filter { $0.seat == .job }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private var headerPill: CGFloat { 44 }
    private var dockScale: CGFloat { headerPill / 56 }

    private var flightReady: Bool {
        flightContent.width > 1 && flightHeader.height > 1 && flightHost.width > 1 && flightRestY > 0
    }

    private var flightProgress: CGFloat {
        guard flightReady, flightTravel > 1 else { return 0 }
        return min(1, max(0, scrolled / flightTravel))
    }

    private var flightScale: CGFloat {
        1 + (dockScale - 1) * flightProgress
    }

    private var flightTravel: CGFloat {
        guard flightHeader.height > 1, flightRestY > 0 else { return 0 }
        return max(0, flightRestY - flightHeader.minY)
    }

    private var flightX: CGFloat {
        let start = flightContent.minX - flightHost.minX
        let end = flightHeader.minX - flightHost.minX - 2 * dockScale
        return start + (end - start) * flightProgress
    }

    private var flightY: CGFloat {
        let start = flightContent.minY - flightHost.minY
        let end = flightHeader.minY - flightHost.minY - 2 * dockScale
        return start + (end - start) * flightProgress
    }

    private var flightWidth: CGFloat {
        let full = max(flightContent.width, 1)
        return full + (min(240, full) - full) * flightProgress
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        staffRow(labels: 1, interactive: flightProgress < 0.02)
                            .fixedSize(horizontal: false, vertical: true)
                            .opacity(flightProgress < 0.02 ? 1 : 0)
                            .allowsHitTesting(flightProgress < 0.02)
                            .background {
                                StaffFrame { trackFlight($0) }
                            }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .pageSky()
                .onScrollGeometryChange(for: CGFloat.self) { geo in
                    max(0, geo.contentOffset.y + geo.contentInsets.top)
                } action: { _, next in
                    guard abs(next - scrolled) > 0.3 else { return }
                    scrolled = next
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(removing: .title)
                .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
                .toolbarBackground(.hidden, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        PropertySwitcher(focus: $focus)
                            .padding(.horizontal, 2)
                            .frame(height: headerPill)
                            .glassEffect(.regular, in: .capsule)
                            .opacity(max(0, 1 - flightProgress / 0.7))
                            .allowsHitTesting(flightProgress < 0.35)
                            .overlay {
                                GeometryReader { geo in
                                    Color.clear
                                        .allowsHitTesting(false)
                                        .onAppear { rememberHeader(geo.frame(in: .global)) }
                                        .onChange(of: geo.frame(in: .global)) { _, frame in rememberHeader(frame) }
                                }
                            }
                    }
                    .sharedBackgroundVisibility(.hidden)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            addingWorker = true
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Add worker")
                    }
                }
                .ternToolbar()
                .sheet(isPresented: $addingWorker) {
                    StaffComposer(seat: .job)
                }
            }
            .pageSky()
            if flightReady, flightProgress > 0.01 {
                staffRow(labels: max(0, 1 - flightProgress * 1.8), interactive: true)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: flightWidth, alignment: .leading)
                    .scaleEffect(flightScale, anchor: .topLeading)
                    .offset(x: flightX, y: flightY)
                    .transaction { $0.animation = nil }
            }
        }
        .background {
            GeometryReader { geo in
                Color.clear
                    .onAppear { flightHost = geo.frame(in: .global) }
                    .onChange(of: geo.frame(in: .global)) { _, frame in
                        guard abs(frame.minY - flightHost.minY) > 0.3 || abs(frame.minX - flightHost.minX) > 0.3 || flightHost == .zero else { return }
                        flightHost = frame
                    }
            }
        }
    }

    private func staffRow(labels: CGFloat, interactive: Bool) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 14) {
                ForEach(people) { person in
                    staffAvatar(person, labels: labels, interactive: interactive)
                }
                if labels > 0.05 {
                    addAvatar
                        .opacity(labels)
                        .allowsHitTesting(labels > 0.4 && interactive)
                }
            }
            .padding(.top, 2)
            .padding(.bottom, 10)
            .padding(.leading, 2)
            .padding(.trailing, 36)
        }
    }

    private var addAvatar: some View {
        Button {
            addingWorker = true
        } label: {
            VStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .frame(width: 56, height: 56)
                    .background(palette.fill, in: Circle())
                Text("Add")
                    .font(.caption)
                    .foregroundStyle(palette.secondary)
                    .lineLimit(1)
                    .frame(width: 64)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add worker")
    }

    private func staffAvatar(_ person: PropertyStaff, labels: CGFloat, interactive: Bool) -> some View {
        let first = person.name.split(separator: " ").first.map(String.init) ?? person.name
        let column = VStack(spacing: 6 * labels) {
            ZStack(alignment: .bottomTrailing) {
                Text(initials(person.name))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background { Circle().fill(avatarTint(person.id)) }
                Text("\(assignedCount(person))")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(palette.ink)
                    .frame(width: 17, height: 17)
                    .background(palette.surface, in: Circle())
                    .overlay { Circle().stroke(palette.line, lineWidth: 0.5) }
                    .offset(x: 3, y: 3)
            }
            Text(first.isEmpty ? "Worker" : first)
                .font(.caption)
                .foregroundStyle(palette.secondary)
                .lineLimit(1)
                .opacity(labels)
                .frame(width: 64, height: 16 * labels)
                .clipped()
        }
        return Group {
            if interactive {
                column.contentShape(Rectangle())
            } else {
                column
            }
        }
        .accessibilityLabel(person.name.isEmpty ? "Worker" : person.name)
    }

    private func initials(_ name: String) -> String {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first)
        let text = String(letters)
        return text.isEmpty ? "?" : text
    }

    private func avatarTint(_ key: String) -> Color {
        var pool = Array(Set(people.map(\.id).filter { !$0.isEmpty }))
        if !key.isEmpty, !pool.contains(key) { pool.append(key) }
        pool.sort()
        let count = max(pool.count, 1)
        let index = pool.firstIndex(of: key) ?? 0
        let hue = (Double(index) / Double(count) + 0.07).truncatingRemainder(dividingBy: 1)
        return Color(hue: hue, saturation: 0.72, brightness: 0.62)
    }

    private func assignedCount(_ person: PropertyStaff) -> Int {
        app.propertyBook.jobs.filter { $0.kind == .maintenance && $0.assignees.contains(person.id) }.count
    }

    private func trackFlight(_ frame: CGRect) {
        guard frame.width > 1, frame.minY > 0, scrolled < 1 else { return }
        if flightRestY <= 0 || abs(frame.minY - flightRestY) > 0.3 { flightRestY = frame.minY }
        guard flightContent == .zero
            || abs(frame.minX - flightContent.minX) > 0.3
            || abs(frame.minY - flightContent.minY) > 0.3
            || abs(frame.width - flightContent.width) > 0.3 else { return }
        flightContent = frame
    }

    private func rememberHeader(_ frame: CGRect) {
        guard frame.width > 1, frame.height > 1 else { return }
        guard abs(frame.minY - flightHeader.minY) > 0.3
            || abs(frame.minX - flightHeader.minX) > 0.3
            || abs(frame.height - flightHeader.height) > 0.3
            || flightHeader == .zero else { return }
        flightHeader = frame
    }
}

private struct PropertyPlaces: View {
    @Binding var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var agreement: WorkRef?
    @State private var contractPreview: ContractFile?
    @State private var lens: [String: String] = [:]
    @Environment(\.openPropertySetup) private var openPropertySetup

    var body: some View {
        NavigationStack {
            ScrollView {
                propertyList
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
            }
            .pageSky()
            .onAppear { ContractLibrary.publish() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    PropertySwitcher(focus: $focus)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        openPropertySetup(nil)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add property")
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
            .sheet(item: $agreement) { unit in
                UnitAgreement(unitID: unit.id)
            }
            .sheet(item: $contractPreview) { file in
                ContractPage(url: file.url)
            }
        }
    }

    private struct UnitLine: Identifiable {
        var id: String
        var title: String
    }

    private struct PropertyCard: Identifiable {
        var id: String
        var title: String
        var units: [UnitLine]?
    }

    private var propertyCards: [PropertyCard] {
        let book = app.propertyBook
        switch focus {
        case .unit(let id):
            guard let unit = book.units.first(where: { $0.id == id }) else { return [] }
            let title = unit.communityID == nil ? book.unitLabel(unit) : unit.number
            return [PropertyCard(id: unit.id, title: title, units: nil)]
        case .community(let id):
            guard let card = communityCard(id, book: book) else { return [] }
            return [card]
        case .all:
            let grouped = book.communities.compactMap { communityCard($0.id, book: book) }
            let alone = book.units.filter { $0.communityID == nil }.map { standalone($0, book: book) }
            return grouped + alone
        }
    }

    private func communityCard(_ id: String, book: PropertyBook) -> PropertyCard? {
        guard let community = book.communities.first(where: { $0.id == id }) else { return nil }
        let units = book.units.filter { $0.communityID == id }.map { unit in
            UnitLine(id: unit.id, title: unit.number)
        }
        return PropertyCard(id: community.id, title: community.name, units: units)
    }

    private func standalone(_ unit: PropertyUnit, book: PropertyBook) -> PropertyCard {
        PropertyCard(id: unit.id, title: book.unitLabel(unit), units: nil)
    }

    private var propertyList: some View {
        VStack(alignment: .leading, spacing: 16) {
            if propertyCards.isEmpty {
                Text("No properties yet.")
                    .font(.callout)
                    .foregroundStyle(palette.secondary)
            } else {
                ForEach(propertyCards) { card in
                    placeCard(card)
                }
            }
        }
    }

    private func placeCard(_ card: PropertyCard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                Text(card.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if card.units != nil {
                    Button {
                        openPropertySetup(card.id)
                    } label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(palette.ink)
                            .frame(width: 32, height: 32)
                            .background(palette.fill, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Add unit to \(card.title)")
                }
            }
            if let units = card.units {
                communityTable(card, units: units)
            } else {
                agreementButton(card.id)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func communityTable(_ card: PropertyCard, units: [UnitLine]) -> some View {
        let rows = units.compactMap { line in app.propertyBook.units.first { $0.id == line.id } }
        let selected = lens[card.id] ?? "All"
        let shown = rows.filter { selected == "All" || $0.occupancy.group == selected }
        let reviews = rows.filter { !$0.reviewNotes.isEmpty }
        return VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(card.id, "All", rows.count, palette.inverse, palette.onInverse)
                    filterChip(card.id, "Occupied", rows.filter { $0.occupancy.group == "Occupied" }.count, Color(red: 0.16, green: 0.42, blue: 0.30), .white)
                    filterChip(card.id, "Notice", rows.filter { $0.occupancy.group == "Notice" }.count, Color(red: 0.42, green: 0.30, blue: 0.12), .white)
                    filterChip(card.id, "Vacant", rows.filter { $0.occupancy.group == "Vacant" }.count, palette.fillStrong, palette.ink)
                }
            }
            if let first = reviews.first {
                Button {
                    agreement = WorkRef(id: first.id)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.subheadline.weight(.semibold))
                        Text(reviews.count == 1 ? "1 detail needs your review" : "\(reviews.count) details need your review")
                            .font(.subheadline.weight(.semibold))
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(palette.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(palette.fill, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            if rows.isEmpty {
                Text("No units yet.")
                    .font(.callout)
                    .foregroundStyle(palette.secondary)
            } else if shown.isEmpty {
                Text("None in this group.")
                    .font(.callout)
                    .foregroundStyle(palette.secondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    unitTable(shown)
                        .background(palette.canvas, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    private func filterChip(_ cardID: String, _ title: String, _ count: Int, _ fill: Color, _ ink: Color) -> some View {
        let on = (lens[cardID] ?? "All") == title
        return Button {
            lens[cardID] = title
        } label: {
            Text("\(title) \(count)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(on ? ink : palette.secondary)
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(on ? fill : palette.fill, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func unitTable(_ units: [PropertyUnit]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 0) {
            GridRow {
                ForEach(["UNIT", "OWNER", "LEASE TERM", "ADVANCE", "PETS", "MAINT/MO"], id: \.self) { title in
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.tertiary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                Color.clear.frame(width: 32, height: 1)
            }
            .frame(minHeight: 36)
            ForEach(units) { unit in
                GridRow {
                    rowText(unit.number, strong: true) { agreement = WorkRef(id: unit.id) }
                    rowText(blank(unit.ownerName)) { agreement = WorkRef(id: unit.id) }
                    rowText(unit.leaseLabel) { agreement = WorkRef(id: unit.id) }
                    rowText(rupees(unit.advance)) { agreement = WorkRef(id: unit.id) }
                    rowText(unit.pets ? "Yes" : "No") { agreement = WorkRef(id: unit.id) }
                    rowText(rupees(unit.maintenance)) { agreement = WorkRef(id: unit.id) }
                    contractEye(unit)
                }
                .frame(minHeight: 52)
                .overlay(alignment: .top) {
                    Rectangle().fill(palette.line).frame(height: 1)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 4)
    }

    private func contractEye(_ unit: PropertyUnit) -> some View {
        let url = ContractLibrary.file(named: unit.contractName)
        return Button {
            guard let url else { return }
            contractPreview = ContractFile(url: url)
        } label: {
            Image(systemName: "eye")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(url == nil ? palette.tertiary : palette.ink)
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(url == nil)
        .accessibilityLabel("View contract")
    }

    private func rowText(_ text: String, strong: Bool = false, open: @escaping () -> Void) -> some View {
        Text(text)
            .font(strong ? .body.weight(.semibold) : .subheadline)
            .foregroundStyle(strong ? palette.ink : palette.secondary)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .frame(maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture(perform: open)
    }

    private func blank(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "—" : trimmed
    }

    private func rupees(_ amount: Int) -> String {
        amount == 0 ? "—" : "₹\(grouped(amount))"
    }

    private func agreementButton(_ unitID: String) -> some View {
        let unit = app.propertyBook.units.first { $0.id == unitID }
        let owner = unit?.ownerName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let contract = unit?.contractName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let covered = unit?.covered.joined(separator: ", ") ?? ""
        return Button {
            agreement = WorkRef(id: unitID)
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(owner.isEmpty ? "Add owner" : owner)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)
                    Text(contract.isEmpty ? "No contract yet" : contract)
                        .font(.caption)
                        .foregroundStyle(palette.secondary)
                        .lineLimit(1)
                    if let unit, unit.leaseLabel != "—" {
                        Text(unit.leaseLabel)
                            .font(.caption)
                            .foregroundStyle(palette.secondary)
                            .lineLimit(1)
                    }
                    if !covered.isEmpty {
                        Text(covered)
                            .font(.caption)
                            .foregroundStyle(palette.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.tertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.fill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(owner.isEmpty ? "Add owner and contract" : "Owner \(owner)")
    }

}

private struct SetupRequest: Identifiable {
    let id = UUID()
    var communityID: String?
}

private struct WorkRef: Identifiable, Hashable {
    var id: String
}

private struct ContractFile: Identifiable {
    var id: String { url.path }
    var url: URL
}

private struct ContractPage: View {
    var url: URL
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ContractDocument(url: url)
                .background(palette.canvas)
                .navigationTitle(url.deletingPathExtension().lastPathComponent)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        ShareLink(item: url) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .accessibilityLabel("Save contract")
                    }
                }
                .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
                .toolbarBackground(palette.canvas, for: .navigationBar)
        }
        .presentationDetents([.large])
        .presentationBackground(palette.canvas)
        .presentationDragIndicator(.visible)
    }
}

private struct ContractDocument: UIViewRepresentable {
    var url: URL

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = .clear
        view.document = PDFDocument(url: url)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if view.document?.documentURL != url {
            view.document = PDFDocument(url: url)
        }
    }
}

private struct UnitAgreement: View {
    var unitID: String
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var owner = ""
    @State private var phone = ""
    @State private var contract = ""
    @State private var start = ""
    @State private var end = ""
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var covered: Set<String> = []
    @State private var occupancy: Occupancy = .vacant
    @State private var advance = ""
    @State private var pets = false
    @State private var maintenance = ""
    @State private var picking = false
    @State private var preview: ContractFile?
    @State private var connecting = false

    var body: some View {
        let number = app.propertyBook.units.first { $0.id == unitID }.map { app.propertyBook.unitLabel($0) } ?? "Unit"
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if editing {
                        editor
                    } else {
                        profile
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .background(palette.canvas)
            .navigationTitle(editing ? "Edit" : number)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if editing {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            reload()
                            editing = false
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            save()
                            editing = false
                        }
                        .disabled(!canSave)
                    }
                } else {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Edit") { editing = true }
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .toolbarBackground(palette.canvas, for: .navigationBar)
            .fileImporter(isPresented: $picking, allowedContentTypes: [.pdf, .image, .plainText]) { result in
                guard case .success(let url) = result else { return }
                let kept = ContractLibrary.keep(url)
                contract = kept.lastPathComponent
                Task {
                    let outcome = await ContractReader.read(url: kept)
                    await MainActor.run {
                        guard outcome.problem == nil else { return }
                        apply(outcome.read)
                    }
                }
            }
            .sheet(item: $preview) { file in
                ContractPage(url: file.url)
            }
            .sheet(isPresented: $connecting) {
                ConnectOwnerSheet(unitID: unitID)
            }
        }
        .presentationDetents([.large])
        .presentationBackground(palette.canvas)
        .presentationDragIndicator(.visible)
        .onAppear(perform: reload)
    }

    private var canSave: Bool {
        !owner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (Int(maintenance.filter(\.isNumber)) ?? 0) > 0
    }

    private var profile: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                fact("Owner", shown(owner))
                fact("Phone", shown(phone))
                fact("Term", PropertyUnit.leaseLabel(start: start, end: end))
                fact("Occupancy", occupancy.rawValue)
                fact("Advance", rupees(Int(advance) ?? 0))
                fact("Pets", pets ? "Yes" : "No")
                fact("Maint/mo", rupees(Int(maintenance) ?? 0))
                contractFact
            }
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            serviceCard(editable: false)
            Button {
                connecting = true
            } label: {
                Text(app.propertyBook.units.first { $0.id == unitID }?.invited == true ? "Invite sent" : "Request to connect")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(palette.onInverse)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(palette.inverse, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 22)
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 16) {
        VStack(alignment: .leading, spacing: 0) {
            field("Owner") {
                TextField("Name", text: $owner)
                    .textInputAutocapitalization(.words)
                    .multilineTextAlignment(.trailing)
            }
            field("Phone") {
                TextField("Phone", text: $phone)
                    .keyboardType(.phonePad)
                    .multilineTextAlignment(.trailing)
            }
            DatePicker("Starts", selection: $startDate, displayedComponents: .date)
                .datePickerStyle(.compact)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .onChange(of: startDate) { old, date in
                    guard editing, !Calendar.current.isDate(old, inSameDayAs: date) || !start.isEmpty else { return }
                    start = Self.stamp(date)
                }
            DatePicker("Ends", selection: $endDate, displayedComponents: .date)
                .datePickerStyle(.compact)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .onChange(of: endDate) { old, date in
                    guard editing, !Calendar.current.isDate(old, inSameDayAs: date) || !end.isEmpty else { return }
                    end = Self.stamp(date)
                }
            field("Advance") {
                TextField("0", text: $advance)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
            }
            Menu {
                Button("Yes") { pets = true }
                Button("No") { pets = false }
            } label: {
                HStack(spacing: 12) {
                    Text("Pets")
                        .foregroundStyle(palette.ink)
                    Spacer(minLength: 12)
                    Text(pets ? "Yes" : "No")
                        .foregroundStyle(palette.secondary)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.tertiary)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
            }
            field("Maint/mo") {
                TextField("0", text: $maintenance)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
            }
            Menu {
                ForEach(Occupancy.allCases) { status in
                    Button(status.rawValue) { occupancy = status }
                }
            } label: {
                HStack(spacing: 12) {
                    Text("Occupancy")
                        .foregroundStyle(palette.ink)
                    Spacer(minLength: 12)
                    Text(occupancy.rawValue)
                        .foregroundStyle(palette.secondary)
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.tertiary)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
            }
            Text("Owner, maintenance, and occupancy are required.")
                .font(.caption)
                .foregroundStyle(palette.secondary)
                .padding(.horizontal, 16)
                .padding(.top, 8)
            HStack(spacing: 12) {
                Button {
                    openContract()
                } label: {
                    HStack(spacing: 12) {
                        Text("Contract")
                            .foregroundStyle(palette.ink)
                        Spacer(minLength: 12)
                        Text(contract.isEmpty ? "None" : contract)
                            .foregroundStyle(contract.isEmpty ? palette.tertiary : palette.secondary)
                            .lineLimit(1)
                    }
                }
                .buttonStyle(.plain)
                .disabled(ContractLibrary.file(named: contract) == nil)
                Button {
                    picking = true
                } label: {
                    Image(systemName: "doc")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Replace contract")
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
        }
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        serviceCard(editable: true)
        }
        .padding(.horizontal, 22)
    }

    private func serviceCard(editable: Bool) -> some View {
        let rows = ContractWork.allCases.filter { editable || covered.contains($0.rawValue) }
        return VStack(alignment: .leading, spacing: 0) {
            Text("Covered")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.secondary)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 6)
            if rows.isEmpty {
                Text("None on this contract.")
                    .foregroundStyle(palette.secondary)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            } else {
                ForEach(rows) { work in
                    let on = covered.contains(work.rawValue)
                    let row = HStack(spacing: 12) {
                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(on ? palette.ink : palette.tertiary)
                        Text(work.rawValue)
                            .foregroundStyle(palette.ink)
                        Spacer(minLength: 8)
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    if editable {
                        Button {
                            if on { covered.remove(work.rawValue) } else { covered.insert(work.rawValue) }
                        } label: {
                            row
                        }
                        .buttonStyle(.plain)
                    } else {
                        row
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 8)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func shown(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "—" : trimmed
    }

    private var contractFact: some View {
        let available = ContractLibrary.file(named: contract) != nil
        return Button {
            openContract()
        } label: {
            HStack(spacing: 12) {
                Text("Contract")
                    .foregroundStyle(palette.secondary)
                Spacer(minLength: 12)
                Text(shown(contract))
                    .foregroundStyle(palette.ink)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                if available {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.tertiary)
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
        }
        .buttonStyle(.plain)
        .disabled(!available)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(palette.line)
                .frame(height: 1)
                .padding(.horizontal, 16)
        }
    }

    private func openContract() {
        guard let url = ContractLibrary.file(named: contract) else { return }
        preview = ContractFile(url: url)
    }

    private func fact(_ title: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            if title != "Owner" {
                Rectangle()
                    .fill(palette.line)
                    .frame(height: 1)
                    .padding(.horizontal, 16)
            }
            HStack(spacing: 12) {
                Text(title)
                    .foregroundStyle(palette.secondary)
                Spacer(minLength: 12)
                Text(value)
                    .foregroundStyle(palette.ink)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
        }
    }

    private func field<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .foregroundStyle(palette.ink)
            control()
                .foregroundStyle(palette.ink)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
    }

    private func reload() {
        ContractLibrary.publish()
        guard let unit = app.propertyBook.units.first(where: { $0.id == unitID }) else { return }
        owner = unit.ownerName
        phone = unit.ownerPhone
        contract = unit.contractName
        start = unit.termStart
        end = unit.termEnd
        startDate = Self.date(unit.termStart) ?? .now
        endDate = Self.date(unit.termEnd) ?? .now
        covered = Set(unit.covered)
        occupancy = unit.occupancy
        advance = unit.advance == 0 ? "" : String(unit.advance)
        pets = unit.pets
        maintenance = unit.maintenance == 0 ? "" : String(unit.maintenance)
    }

    private static func date(_ text: String) -> Date? {
        let parser = DateFormatter()
        parser.calendar = Calendar(identifier: .gregorian)
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        return parser.date(from: text)
    }

    private static func stamp(_ date: Date) -> String {
        let parser = DateFormatter()
        parser.calendar = Calendar(identifier: .gregorian)
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        return parser.string(from: date)
    }

    private func apply(_ read: ReadContract) {
        if !read.owner.isEmpty { owner = read.owner }
        if !read.phone.isEmpty { phone = read.phone }
        if !read.start.isEmpty {
            start = read.start
            if let date = Self.date(read.start) { startDate = date }
        }
        if !read.end.isEmpty {
            end = read.end
            if let date = Self.date(read.end) { endDate = date }
        }
        if !read.services.isEmpty { covered = Set(read.services) }
        occupancy = read.occupancy
        if let amount = read.advance { advance = amount == 0 ? "" : String(amount) }
        if let allowed = read.pets { pets = allowed }
        if let amount = read.maintenance { maintenance = amount == 0 ? "" : String(amount) }
    }

    private func save() {
        var book = app.propertyBook
        guard let index = book.units.firstIndex(where: { $0.id == unitID }) else { return }
        book.units[index].ownerName = owner.trimmingCharacters(in: .whitespacesAndNewlines)
        book.units[index].ownerPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        book.units[index].contractName = contract.trimmingCharacters(in: .whitespacesAndNewlines)
        book.units[index].termStart = start.trimmingCharacters(in: .whitespacesAndNewlines)
        book.units[index].termEnd = end.trimmingCharacters(in: .whitespacesAndNewlines)
        book.units[index].covered = ContractWork.allCases.map(\.rawValue).filter { covered.contains($0) }
        book.units[index].occupancy = occupancy
        book.units[index].advance = Int(advance.filter(\.isNumber)) ?? 0
        book.units[index].pets = pets
        book.units[index].maintenance = Int(maintenance.filter(\.isNumber)) ?? 0
        app.saveProperty(book)
    }

    private func rupees(_ amount: Int) -> String {
        amount == 0 ? "—" : "₹\(grouped(amount))"
    }
}

private struct AssignMaintenance: View {
    var jobID: String
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss

    private var job: ServiceJob? {
        app.propertyBook.jobs.first { $0.id == jobID }
    }

    private var workers: [PropertyStaff] {
        app.propertyBook.staff
            .filter { $0.seat == .job }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if workers.isEmpty {
                        Text("Add a worker before assigning maintenance.")
                            .font(.body)
                            .foregroundStyle(palette.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ForEach(workers) { person in
                        let on = job?.assignees.contains(person.id) == true
                        Button {
                            toggle(person.id)
                        } label: {
                            HStack(spacing: 12) {
                                Text(person.name.isEmpty ? "Worker" : person.name)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(palette.ink)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 22, weight: .semibold))
                                    .foregroundStyle(on ? palette.ink : palette.tertiary)
                            }
                            .padding(16)
                            .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(22)
            }
            .background(palette.canvas)
            .navigationTitle(job?.title ?? "Maintenance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func toggle(_ personID: String) {
        var book = app.propertyBook
        guard let index = book.jobs.firstIndex(where: { $0.id == jobID }), book.jobs[index].kind == .maintenance else { return }
        if book.jobs[index].assignees.contains(personID) {
            book.jobs[index].assignees.removeAll { $0 == personID }
        } else {
            book.jobs[index].assignees.append(personID)
        }
        app.saveProperty(book)
    }
}

private struct ConnectOwnerSheet: View {
    var unitID: String
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""

    var body: some View {
        let unit = app.propertyBook.units.first { $0.id == unitID }
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("They get an email from you, then this unit is on their Trytern account. They do not set the property up again.")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
                TextField("Owner email", text: $email)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .ternField()
                Spacer()
            }
            .padding(22)
            .background(palette.canvas)
            .navigationTitle("Request to connect")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Send") { send() }
                        .disabled(!email.contains("@") || email.count < 6)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear { email = unit?.ownerEmail ?? "" }
    }

    private func send() {
        let typed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard typed.contains("@"), typed.count >= 6 else { return }
        var book = app.propertyBook
        guard let index = book.units.firstIndex(where: { $0.id == unitID }) else { return }
        book.units[index].ownerEmail = typed
        book.units[index].invited = true
        app.saveProperty(book)
        let name = book.unitLabel(book.units[index])
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = typed
        parts.queryItems = [
            URLQueryItem(name: "subject", value: "You are invited to Trytern"),
            URLQueryItem(name: "body", value: "You are invited to Trytern by your manager. Sign in with Google and \(name) is added to your account. No setup is needed.")
        ]
        if let url = parts.url {
            UIApplication.shared.open(url)
        }
        dismiss()
    }
}

private struct JobPostSheet: View {
    var focus: PropertyFocus
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var unitID = ""
    @State private var day = Date()
    @State private var clock = Date()
    @State private var fee = ""

    private var ready: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !unitID.isEmpty
            && (Int(fee.filter(\.isNumber)) ?? 0) > 0
    }

    var body: some View {
        let units = app.propertyBook.units(matching: focus)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    TextField("What needs doing?", text: $title)
                        .ternField()
                    Menu {
                        ForEach(units) { unit in
                            Button(app.propertyBook.unitLabel(unit)) { unitID = unit.id }
                        }
                    } label: {
                        HStack {
                            Text(unitID.isEmpty ? "Unit" : (app.propertyBook.units.first { $0.id == unitID }.map { app.propertyBook.unitLabel($0) } ?? "Unit"))
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(palette.ink)
                        .ternField()
                    }
                    DatePicker("Date", selection: $day, displayedComponents: .date)
                        .datePickerStyle(.compact)
                    DatePicker("Time", selection: $clock, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.compact)
                    TextField("Fee", text: $fee)
                        .keyboardType(.numberPad)
                        .ternField()
                    Text("Date, time, and fee are required before this can be posted.")
                        .font(.caption)
                        .foregroundStyle(palette.secondary)
                }
                .padding(22)
            }
            .background(palette.canvas)
            .navigationTitle("Post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") { post() }
                        .disabled(!ready)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func post() {
        guard ready else { return }
        var book = app.propertyBook
        let unit = book.units.first { $0.id == unitID }
        let stamp = DateFormatter()
        stamp.calendar = Calendar(identifier: .gregorian)
        stamp.locale = Locale(identifier: "en_US_POSIX")
        stamp.dateFormat = "yyyy-MM-dd"
        book.jobs.insert(ServiceJob(
            id: UUID().uuidString,
            unitID: unitID,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            done: false,
            communityID: unit?.communityID,
            kind: .job,
            day: stamp.string(from: day),
            clock: clock.formatted(date: .omitted, time: .shortened),
            fee: Int(fee.filter(\.isNumber)) ?? 0
        ), at: 0)
        app.saveProperty(book)
        dismiss()
    }
}

private struct StaffFrame: View {
    var onChange: (CGRect) -> Void

    var body: some View {
        GeometryReader { geo in
            Color.clear
                .onAppear { onChange(geo.frame(in: .global)) }
                .onChange(of: geo.frame(in: .global)) { _, frame in onChange(frame) }
        }
    }
}

private struct StaffComposer: View {
    var seat: StaffSeat
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var dial = DialCodes.all[0]
    @State private var digits = ""
    @State private var trade: Trade?
    @State private var custom = ""
    @State private var choosingTrade = false
    @State private var choosingCode = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    editorRow("Name") {
                        TextField("Name", text: $name)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack(spacing: 8) {
                        Button {
                            choosingCode = true
                        } label: {
                            HStack(spacing: 4) {
                                Text(dial.dial)
                                    .font(.body.weight(.semibold))
                                Image(systemName: "chevron.down")
                                    .font(.caption.weight(.semibold))
                            }
                            .foregroundStyle(palette.ink)
                            .padding(.horizontal, 12)
                            .frame(height: 44)
                            .background(palette.fill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        TextField("00000 00000", text: $digits)
                            .keyboardType(.phonePad)
                            .multilineTextAlignment(.trailing)
                            .foregroundStyle(palette.ink)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .onChange(of: digits) { _, value in
                                let next = String(value.filter(\.isNumber).prefix(dial.length))
                                if next != value { digits = next }
                            }
                    }
                    .listRowBackground(palette.canvas)
                    .listRowSeparatorTint(palette.line)
                    Button {
                        choosingTrade = true
                    } label: {
                        HStack(spacing: 12) {
                            Text("Category")
                                .foregroundStyle(palette.ink)
                            Spacer(minLength: 12)
                            Text(trade?.rawValue ?? "Choose")
                                .foregroundStyle(trade == nil ? palette.tertiary : palette.secondary)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(palette.canvas)
                    .listRowSeparatorTint(palette.line)
                    if trade == .custom {
                        editorRow("Trade") {
                            TextField("Trade name", text: $custom)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .listRowSpacing(0)
            .environment(\.defaultMinListRowHeight, 0)
            .scrollContentBackground(.hidden)
            .background(palette.canvas)
            .navigationTitle("Add")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        save()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel("Save")
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .sheet(isPresented: $choosingTrade) {
                TradeSheet(trade: $trade)
            }
            .sheet(isPresented: $choosingCode) {
                CodeSheet { code in
                    dial = code
                    digits = String(digits.filter(\.isNumber).prefix(code.length))
                    choosingCode = false
                }
            }
        }
        .presentationDetents([.large])
        .presentationBackground(palette.canvas)
        .presentationDragIndicator(.visible)
    }

    private func editorRow<Field: View>(_ title: String, @ViewBuilder field: () -> Field) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .foregroundStyle(palette.ink)
            field()
                .foregroundStyle(palette.ink)
        }
        .listRowBackground(palette.canvas)
        .listRowSeparatorTint(palette.line)
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        guard digits.count == dial.length else { return }
        guard let trade else {
            choosingTrade = true
            return
        }
        let named = custom.trimmingCharacters(in: .whitespaces)
        if trade == .custom, named.isEmpty { return }
        var book = app.propertyBook
        book.staff.append(PropertyStaff(
            id: UUID().uuidString,
            name: trimmed,
            trade: seat == .job ? trade : .custom,
            customTrade: seat == .job && trade == .custom ? named : "",
            phone: "\(dial.dial) \(digits)",
            seat: seat
        ))
        app.saveProperty(book)
        dismiss()
    }
}

private struct TradeSheet: View {
    @Binding var trade: Trade?
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Trade.allCases) { item in
                    Button {
                        trade = item
                        dismiss()
                    } label: {
                        HStack {
                            Text(item.rawValue)
                                .foregroundStyle(palette.ink)
                            Spacer()
                            if trade == item {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(palette.ink)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(palette.canvas)
                    .listRowSeparatorTint(palette.line)
                }
            }
            .listStyle(.plain)
            .listRowSpacing(0)
            .environment(\.defaultMinListRowHeight, 0)
            .scrollContentBackground(.hidden)
            .background(palette.canvas)
            .navigationTitle("Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
        }
        .presentationDetents([.medium])
        .presentationBackground(palette.canvas)
        .presentationDragIndicator(.visible)
    }
}

private struct UnitComposer: View {
    var communityID: String?
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var number = ""
    @State private var occupancy: Occupancy = .vacant
    @State private var chosenCommunity = ""
    @State private var place = ""

    var body: some View {
        let book = app.propertyBook
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Unit number", text: $number)
                    .ternField()
                Picker("Occupancy", selection: $occupancy) {
                    ForEach(Occupancy.allCases) { status in
                        Text(status.rawValue).tag(status)
                    }
                }
                Menu {
                    Button("On its own") { chosenCommunity = "" }
                    ForEach(book.communities) { community in
                        Button(community.name) { chosenCommunity = community.id }
                    }
                } label: {
                    HStack {
                        Text(communityTitle)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(palette.ink)
                    .ternField()
                }
                if chosenCommunity.isEmpty {
                    TextField("Community it sits in", text: $place)
                        .textInputAutocapitalization(.words)
                        .ternField()
                }
                Spacer()
            }
            .padding(22)
            .background(palette.canvas)
            .navigationTitle("Unit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(number.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear { chosenCommunity = communityID ?? "" }
    }

    private var communityTitle: String {
        if chosenCommunity.isEmpty { return "On its own" }
        return app.propertyBook.communities.first { $0.id == chosenCommunity }?.name ?? "Community"
    }

    private func save() {
        var book = app.propertyBook
        let typedPlace = place.trimmingCharacters(in: .whitespacesAndNewlines)
        let matched = chosenCommunity.isEmpty
            ? book.communities.first { $0.name.caseInsensitiveCompare(typedPlace) == .orderedSame }?.id
            : chosenCommunity
        book.units.append(PropertyUnit(
            id: UUID().uuidString,
            number: number.trimmingCharacters(in: .whitespaces),
            occupancy: occupancy,
            rent: 0,
            maintenance: 0,
            communityID: matched,
            place: matched == nil && !typedPlace.isEmpty ? typedPlace : nil
        ))
        app.saveProperty(book)
        dismiss()
    }
}

private struct CommunityComposer: View {
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var numbers = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Community name", text: $name)
                    .textInputAutocapitalization(.words)
                    .ternField()
                TextField("Units, separated by commas", text: $numbers)
                    .ternField()
                Text("Name the villa or apartment community, then the units you manage there.")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
                Spacer()
            }
            .padding(22)
            .background(palette.canvas)
            .navigationTitle("Community")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var parsedNumbers: [String] {
        numbers
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func save() {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        var book = app.propertyBook
        if let existing = book.communities.first(where: { $0.name.caseInsensitiveCompare(title) == .orderedSame }) {
            addUnits(title, to: existing.id, book: &book)
            app.saveProperty(book)
            dismiss()
            return
        }
        let id = UUID().uuidString
        book.communities.append(PropertyCommunity(id: id, name: title, occupancy: .vacant))
        addUnits(title, to: id, book: &book)
        if book.community.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            book.community = title
        }
        app.saveProperty(book)
        dismiss()
    }

    private func addUnits(_ title: String, to communityID: String, book: inout PropertyBook) {
        for number in parsedNumbers {
            if let index = book.units.firstIndex(where: {
                $0.communityID == nil
                    && $0.number.caseInsensitiveCompare(number) == .orderedSame
                    && ($0.place ?? "").caseInsensitiveCompare(title) == .orderedSame
            }) {
                book.units[index].communityID = communityID
                book.units[index].place = nil
            } else if !book.units.contains(where: { $0.communityID == communityID && $0.number.caseInsensitiveCompare(number) == .orderedSame }) {
                book.units.append(PropertyUnit(
                    id: UUID().uuidString,
                    number: number,
                    occupancy: .vacant,
                    rent: 0,
                    maintenance: 0,
                    communityID: communityID
                ))
            }
        }
        for index in book.units.indices where book.units[index].communityID == nil && (book.units[index].place ?? "").caseInsensitiveCompare(title) == .orderedSame {
            book.units[index].communityID = communityID
            book.units[index].place = nil
        }
    }
}

struct PropertySetup: View {
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var step = 0
    @State private var community = ""
    @State private var scope: BookScope = .units
    @State private var numbers = ""
    @State private var units: [PropertyUnit] = []
    @State private var staff: [PropertyStaff] = []
    @State private var addingStaff = false
    @State private var contact = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if step > 0 {
                    Button {
                        if step == 3, scope == .community {
                            step = 0
                        } else {
                            step -= 1
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(palette.ink)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Button { app.go(.gate) } label: {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .frame(width: 44, height: 44)
                        .background(palette.fill, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(title)
                        .font(.system(size: 28, weight: .medium))
                        .foregroundStyle(palette.ink)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                    stepBody
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
            }
            Button(action: advance) {
                Text(step == 3 ? "Go to manage" : "Continue")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(canContinue ? palette.onInverse : palette.tertiary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(canContinue ? palette.inverse : palette.fill, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canContinue)
            .padding(.horizontal, 22)
            .padding(.bottom, 12)
        }
        .pageSky()
        .sheet(isPresented: $addingStaff) {
            SetupStaffSheet { person in
                staff.append(person)
            }
        }
    }

    private var title: String {
        switch step {
        case 0: "What are you managing?"
        case 1: "Unit numbers"
        case 2: "Occupancy"
        default: "Staff"
        }
    }

    private var detail: String {
        switch step {
        case 0: "Name the property, then choose individual units or the whole property."
        case 1: "Separate unit numbers with commas."
        case 2: "Set now. You can change each one later."
        default: "Plumber, carpenter, electrician, or a custom trade."
        }
    }

    @ViewBuilder
    private var stepBody: some View {
        switch step {
        case 0:
            TextField("Property name", text: $community)
                .textInputAutocapitalization(.words)
                .ternField()
            choice(.units, "Individual units")
            choice(.community, "Whole property")
        case 1:
            TextField("12A, 12B, 14", text: $numbers)
                .ternField()
        case 2:
            ForEach($units) { $unit in
                HStack {
                    Text(unit.number)
                        .foregroundStyle(palette.ink)
                    Spacer()
                    Menu {
                        ForEach(Occupancy.allCases) { status in
                            Button(status.rawValue) { unit.occupancy = status }
                        }
                    } label: {
                        Text(unit.occupancy.rawValue)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondary)
                            .multilineTextAlignment(.trailing)
                    }
                }
                .padding(16)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        default:
            if scope == .units {
                ForEach($units) { $unit in
                    HStack {
                        Text(unit.number).foregroundStyle(palette.ink)
                        Spacer()
                        Menu {
                            ForEach(Occupancy.allCases) { status in
                                Button(status.rawValue) { unit.occupancy = status }
                            }
                        } label: {
                            Text(unit.occupancy.rawValue)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.secondary)
                        }
                    }
                }
            }
            ForEach(staff) { person in
                HStack {
                    Text(person.name).foregroundStyle(palette.ink)
                    Spacer()
                    Text(person.label)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                }
                .padding(16)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            Button("Add staff") { addingStaff = true }
                .font(.body.weight(.semibold))
                .foregroundStyle(palette.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(palette.fill, in: Capsule())
            TextField("Invite the owner, email or phone", text: $contact)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .ternField()
        }
    }

    private func choice(_ next: BookScope, _ title: String) -> some View {
        let on = scope == next
        return Button {
            scope = next
        } label: {
            HStack {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(on ? palette.onInverse : palette.ink)
                Spacer()
                if on {
                    Image(systemName: "checkmark")
                        .foregroundStyle(palette.onInverse)
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(on ? palette.inverse : palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(palette.line, lineWidth: on ? 0 : 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var canContinue: Bool {
        switch step {
        case 0: return !community.trimmingCharacters(in: .whitespaces).isEmpty
        case 1: return !parsedNumbers.isEmpty
        default: return true
        }
    }

    private var parsedNumbers: [String] {
        numbers
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func advance() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if step == 0, scope == .community {
            step = 3
            return
        }
        if step == 1 {
            let existing = Dictionary(uniqueKeysWithValues: units.map { ($0.number, $0) })
            units = parsedNumbers.map { number in
                existing[number] ?? PropertyUnit(
                    id: UUID().uuidString,
                    number: number,
                    occupancy: .owner,
                    rent: 0,
                    maintenance: 0
                )
            }
        }
        if step == 3 {
            finish()
            return
        }
        step += 1
    }

    private func finish() {
        let typed = contact.trimmingCharacters(in: .whitespacesAndNewlines)
        let book = PropertyBook(
            community: community.trimmingCharacters(in: .whitespacesAndNewlines),
            scope: scope,
            units: units,
            staff: staff,
            jobs: [],
            ownerContact: typed,
            ownerStatus: typed.count >= 6 ? "pending" : ""
        )
        app.openProperty(book)
        if typed.count >= 6 {
            Task {
                try? await PropertyStore.invite(kind: "invite_owner", contact: typed, community: book.community)
            }
        }
    }
}

private struct SetupStaffSheet: View {
    var onAdd: (PropertyStaff) -> Void
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var phone = ""
    @State private var trade: Trade = .plumber
    @State private var custom = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Name", text: $name).ternField()
                TextField("Phone", text: $phone).keyboardType(.phonePad).ternField()
                Picker("Trade", selection: $trade) {
                    ForEach(Trade.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                if trade == .custom {
                    TextField("Trade name", text: $custom).ternField()
                }
                Spacer()
            }
            .padding(22)
            .background(palette.canvas)
            .navigationTitle("Staff")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(PropertyStaff(
                            id: UUID().uuidString,
                            name: name.trimmingCharacters(in: .whitespaces),
                            trade: trade,
                            customTrade: custom.trimmingCharacters(in: .whitespaces),
                            phone: phone.trimmingCharacters(in: .whitespaces)
                        ))
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

struct OwnerInviteBanner: View {
    @Environment(\.palette) private var palette
    @State private var invites: [PropertyInvite] = []

    var body: some View {
        Group {
            if !invites.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(invites) { invite in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(invite.kind == "assign_manager"
                                 ? "An owner asked you to manage \(invite.community.isEmpty ? "their home" : invite.community)."
                                 : "A property manager invited you\(invite.community.isEmpty ? "" : " to \(invite.community)").")
                                .font(.subheadline)
                                .foregroundStyle(palette.ink)
                            Button("Approve") {
                                approve(invite)
                            }
                            .font(.body.weight(.semibold))
                            .foregroundStyle(palette.onInverse)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(palette.inverse, in: Capsule())
                        }
                        .padding(16)
                        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
                .padding(.horizontal, 18)
            }
        }
        .task { invites = await PropertyStore.incoming().filter { $0.status == "pending" } }
    }

    private func approve(_ invite: PropertyInvite) {
        Task {
            if await PropertyStore.approve(invite) {
                invites.removeAll { $0.id == invite.id }
            }
        }
    }
}

struct PropertyAssignSheet: View {
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var contact = ""
    @State private var notice = ""
    @State private var lookup = ""
    @State private var found: [PropertyInvite] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Assign a property manager with their email or phone. They approve on their account.")
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                    TextField("Email or phone", text: $contact)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .ternField()
                    Button("Send") { assign() }
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.onInverse)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(palette.inverse, in: Capsule())
                        .disabled(contact.trimmingCharacters(in: .whitespacesAndNewlines).count < 6)
                    if !notice.isEmpty {
                        Text(notice)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondary)
                    }
                    Text("Invitations")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.secondary)
                        .padding(.top, 8)
                    TextField("Find with email or phone", text: $lookup)
                        .textInputAutocapitalization(.never)
                        .ternField()
                    Button("Look up") { search() }
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(palette.fill, in: Capsule())
                    ForEach(found) { invite in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(invite.community.isEmpty ? "Invitation" : invite.community)
                                .foregroundStyle(palette.ink)
                            Button("Approve") {
                                Task {
                                    if await PropertyStore.approve(invite) {
                                        found.removeAll { $0.id == invite.id }
                                    }
                                }
                            }
                            .font(.body.weight(.semibold))
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
                .padding(22)
            }
            .background(palette.canvas)
            .navigationTitle("Property manager")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .task { found = await PropertyStore.incoming().filter { $0.kind == "invite_owner" && $0.status == "pending" } }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func assign() {
        let typed = contact.trimmingCharacters(in: .whitespacesAndNewlines)
        guard typed.count >= 6 else { return }
        Task {
            do {
                try await PropertyStore.invite(kind: "assign_manager", contact: typed, community: "")
                notice = "Sent. They can approve it."
                contact = ""
            } catch {
                notice = "Couldn't send that. Try again."
            }
        }
    }

    private func search() {
        Task { found = await PropertyStore.find(contact: lookup) }
    }
}
