import SwiftUI
import Translation

private enum ManagedSection: Hashable {
    case dashboard, jobs
}

private enum ManagedLane: Hashable {
    case work, postings
}

struct ManagedWorkerView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var section: ManagedSection = .dashboard
    @State private var profile = false
    @State private var choosingLanguage = false
    @State private var safeBottom: CGFloat = 34
    @State private var speech = WorkerSpeech()
    @State private var reader = WorkerReader()
    @State private var translation: TranslationSession.Configuration?

    private var voice: String {
        app.workerLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var person: PropertyStaff? {
        let staff = app.propertyBook.staff
        return staff.first { $0.id == app.managedWorkerID } ?? staff.first
    }

    var body: some View {
        let language = voice
        Group {
            if language.isEmpty {
                WorkerLanguageScreen(current: "", gate: true) { code in
                    app.chooseWorkerLanguage(code)
                }
            } else {
                shell
            }
        }
        .animation(.smooth(duration: 0.35), value: language.isEmpty)
        .environment(\.layoutDirection, WorkerLanguage.isRTL(language) ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: language.isEmpty ? "en" : language))
        .translationTask(translation) { session in
            await translate(session)
        }
        .onChange(of: translationKey, initial: true) { _, key in
            speech.reset(to: voice)
            guard !key.isEmpty else {
                translation = nil
                return
            }
            var next = TranslationSession.Configuration(
                source: nil,
                target: Locale.Language(identifier: WorkerLanguage.canonical(voice))
            )
            next.invalidate()
            translation = next
        }
    }

    private var shell: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch section {
                case .dashboard: dashboard
                case .jobs: jobs
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .dockClearance(DockClearance.overlap(bar: ManagedDock.barHeight, gap: ManagedDock.screenGap, safeBottom: safeBottom))
            ManagedDock(section: $section, label: say)
                .padding(.horizontal, 12)
                .padding(.bottom, ManagedDock.screenGap - safeBottom)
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
        .sheet(isPresented: $profile) {
            ManagedWorkerProfile(name: person?.name ?? "", trade: person?.label ?? "")
        }
        .sheet(isPresented: $choosingLanguage) {
            NavigationStack {
                WorkerLanguageScreen(current: voice, gate: false) { code in
                    app.chooseWorkerLanguage(code)
                    choosingLanguage = false
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .close) { choosingLanguage = false }
                    }
                }
                .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            }
            .presentationDetents([.large])
            .presentationBackground(palette.canvas)
            .presentationDragIndicator(.visible)
        }
    }

    private var dashboard: some View {
        let open = maintenance.filter { !$0.done }
        let posted = openPostings.count
        let postedLine = posted == 1 ? "1 job posting is open." : "\(posted) job postings are open."
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if open.isEmpty {
                        note(say("No maintenance assigned yet."))
                    } else {
                        block(say("Maintenance"), open, track: true, reader: reader, language: voice)
                    }
                    if posted > 0 {
                        note(say(postedLine))
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .pageSky()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar { bar }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
        }
    }

    private var jobs: some View {
        ManagedJobs(say: say, person: person, onLanguage: { choosingLanguage = true }, onProfile: { profile = true })
    }

    @ToolbarContentBuilder
    private var bar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            WorkerBarButtons(languageLabel: say("Language"), profileLabel: say("Profile"), onLanguage: { choosingLanguage = true }, onProfile: { profile = true }) {
                Image(systemName: "person.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(palette.ink)
            }
        }
        .sharedBackgroundVisibility(.hidden)
    }

    private var maintenance: [ServiceJob] {
        guard let person else { return [] }
        return app.propertyBook.jobs
            .filter { $0.kind == .maintenance && $0.assignees.contains(person.id) }
            .sorted { left, right in
                if left.done != right.done { return !left.done }
                return left.title.localizedStandardCompare(right.title) == .orderedAscending
            }
    }

    private var openPostings: [ServiceJob] {
        app.propertyBook.jobs.filter { $0.kind == .job && !$0.done && $0.assignees.isEmpty }
    }

    private func block(_ title: String, _ jobs: [ServiceJob], track: Bool, reader: WorkerReader, language: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundStyle(palette.ink)
            VStack(spacing: 8) {
                ForEach(jobs) { job in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(say(job.title))
                                .font(.callout)
                                .foregroundStyle(palette.ink)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            Text(say(place(job)))
                                .font(.caption)
                                .foregroundStyle(palette.secondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            reader.toggle(job.id, text: say(job.title), language: language)
                        } label: {
                            Image(systemName: reader.speakingID == job.id ? "stop.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(palette.onInverse)
                                .frame(width: 36, height: 36)
                                .background(palette.inverse, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(say("Listen"))
                        if track {
                            Button {
                                toggle(job)
                            } label: {
                                Image(systemName: job.done ? "arrow.uturn.backward" : "checkmark")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(job.done ? palette.ink : palette.onInverse)
                                    .frame(width: 36, height: 36)
                                    .background(job.done ? palette.fill : palette.inverse, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(palette.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func place(_ job: ServiceJob) -> String {
        if !job.unitID.isEmpty { return app.propertyBook.unitNumber(job.unitID) }
        if let id = job.communityID, let name = app.propertyBook.communities.first(where: { $0.id == id })?.name {
            return name
        }
        return "All units"
    }

    private func toggle(_ job: ServiceJob) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        var book = app.propertyBook
        guard let index = book.jobs.firstIndex(where: { $0.id == job.id }) else { return }
        book.jobs[index].done.toggle()
        app.saveProperty(book)
    }

    private func say(_ source: String) -> String {
        speech.show(source, language: voice)
    }

    private var translationKey: String {
        let language = WorkerLanguage.canonical(voice)
        guard !voice.isEmpty, language != "en" else { return "" }
        return language + "\n" + sources.joined(separator: "\n")
    }

    private var sources: [String] {
        var lines = [
            "Worker", "Language", "Profile", "Maintenance", "No maintenance assigned yet.",
            "1 job posting is open.", "Dashboard", "Jobs", "Work", "Postings",
            "Apply", "Taken", "Done", "Listen", "Nothing assigned yet.", "No job postings yet.", "Community",
            "All units", "Log out", "Managed worker"
        ]
        let posted = openPostings.count
        if posted == 1 {
            lines.append("1 job posting is open.")
        } else if posted > 1 {
            lines.append("\(posted) job postings are open.")
        }
        lines.append(contentsOf: app.propertyBook.jobs.map(\.title))
        lines.append(contentsOf: app.propertyBook.units.map { app.propertyBook.unitNumber($0.id) })
        var seen: Set<String> = []
        return lines.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    private func translate(_ session: TranslationSession) async {
        let language = WorkerLanguage.canonical(voice)
        let pending = sources.filter { key in
            speech.text[key] == nil && WorkerLines.line(key, language) == key
        }
        guard !pending.isEmpty else { return }
        guard (try? await session.prepareTranslation()) != nil else { return }
        var pairs: [(String, String)] = []
        for source in pending {
            guard WorkerLanguage.canonical(voice) == language else { return }
            guard let response = try? await session.translate(source) else { continue }
            pairs.append((response.sourceText, response.targetText))
        }
        speech.keep(pairs)
    }
}

private struct ManagedJobs: View {
    var say: (String) -> String
    var person: PropertyStaff?
    var onLanguage: () -> Void
    var onProfile: () -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @State private var lane: ManagedLane = .work
    @State private var opened: String?
    @State private var reader = WorkerReader()

    private var maintenance: [ServiceJob] {
        guard let person else { return [] }
        return app.propertyBook.jobs
            .filter { $0.kind == .maintenance && $0.assignees.contains(person.id) }
            .sorted { left, right in
                if left.done != right.done { return !left.done }
                return left.title.localizedStandardCompare(right.title) == .orderedAscending
            }
    }

    private var mine: [ServiceJob] {
        guard let person else { return [] }
        return app.propertyBook.jobs.filter { $0.kind == .job && $0.assignees.contains(person.id) }
    }

    private var open: [ServiceJob] {
        app.propertyBook.jobs.filter { $0.kind == .job && $0.assignees.isEmpty && !$0.done }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                lanes
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        switch lane {
                        case .work:
                            if maintenance.isEmpty {
                                empty(say("Nothing assigned yet."))
                            } else {
                                ForEach(maintenance) { job in
                                    workRow(job)
                                }
                            }
                        case .postings:
                            if mine.isEmpty, open.isEmpty {
                                empty(say("No job postings yet."))
                            }
                            ForEach(mine) { job in
                                Button {
                                    opened = job.id
                                } label: {
                                    postingRow(job, taken: true)
                                }
                                .buttonStyle(.plain)
                            }
                            ForEach(open) { job in
                                postingRow(job, taken: false)
                            }
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .pageSky()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(say("Jobs"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(palette.ink)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(palette.fill, in: Capsule())
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .topBarTrailing) {
                    WorkerBarButtons(languageLabel: say("Language"), profileLabel: say("Profile"), onLanguage: onLanguage, onProfile: onProfile) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(palette.ink)
                    }
                }
                .sharedBackgroundVisibility(.hidden)
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .ternToolbar()
            .sheet(item: openedJob) { job in
                ManagedJobDetail(jobID: job.id, say: say)
            }
        }
    }

    private var openedJob: Binding<ServiceJob?> {
        Binding(
            get: { app.propertyBook.jobs.first { $0.id == opened } },
            set: { opened = $0?.id }
        )
    }

    private var lanes: some View {
        HStack(spacing: 2) {
            laneChip(.work, say("Work"), maintenance.filter { !$0.done }.count)
            laneChip(.postings, say("Community"), open.count)
        }
        .padding(2)
        .frame(height: 32)
        .background(palette.fill, in: Capsule())
    }

    private func laneChip(_ item: ManagedLane, _ title: String, _ count: Int) -> some View {
        let on = lane == item
        return Button {
            lane = item
        } label: {
            HStack(spacing: 6) {
                Text(title).lineLimit(1)
                if count > 0 {
                    Text("\(count)")
                        .font(.system(size: 11, weight: .bold))
                        .padding(.horizontal, 5)
                        .frame(minWidth: 16, minHeight: 16)
                        .background(on ? palette.inverse : palette.surface, in: Capsule())
                        .foregroundStyle(on ? palette.onInverse : palette.ink)
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(on ? palette.ink : palette.secondary)
            .frame(maxWidth: .infinity)
            .frame(height: 28)
            .background(on ? palette.surface : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func workRow(_ job: ServiceJob) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(say(job.title))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(say(place(job)))
                    .font(.caption)
                    .foregroundStyle(palette.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                reader.toggle(job.id, text: say(job.title), language: app.workerLanguage)
            } label: {
                Image(systemName: reader.speakingID == job.id ? "stop.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.onInverse)
                    .frame(width: 36, height: 36)
                    .background(palette.inverse, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(say("Listen"))
            Button {
                toggle(job)
            } label: {
                Image(systemName: job.done ? "arrow.uturn.backward" : "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(job.done ? palette.ink : palette.onInverse)
                    .frame(width: 36, height: 36)
                    .background(job.done ? palette.fill : palette.inverse, in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func postingRow(_ job: ServiceJob, taken: Bool) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(say(job.title))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(palette.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(say(postingDetail(job, taken: taken)))
                    .font(.caption)
                    .foregroundStyle(palette.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if taken {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.tertiary)
            } else {
                Button {
                    take(job)
                } label: {
                    Text(say("Apply"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.onInverse)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(palette.inverse, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func empty(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(palette.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func place(_ job: ServiceJob) -> String {
        if !job.unitID.isEmpty { return app.propertyBook.unitNumber(job.unitID) }
        if let id = job.communityID, let name = app.propertyBook.communities.first(where: { $0.id == id })?.name {
            return name
        }
        return "All units"
    }

    private func postingDetail(_ job: ServiceJob, taken: Bool) -> String {
        var parts = [taken ? "Taken · \(place(job))" : place(job)]
        if !job.day.isEmpty { parts.append(job.day) }
        if !job.clock.isEmpty { parts.append(job.clock) }
        if job.fee > 0 { parts.append("₹\(grouped(job.fee))") }
        return parts.joined(separator: " · ")
    }

    private func toggle(_ job: ServiceJob) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        var book = app.propertyBook
        guard let index = book.jobs.firstIndex(where: { $0.id == job.id }) else { return }
        book.jobs[index].done.toggle()
        app.saveProperty(book)
    }

    private func take(_ job: ServiceJob) {
        guard let person, job.assignees.isEmpty else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        var book = app.propertyBook
        guard let index = book.jobs.firstIndex(where: { $0.id == job.id }), book.jobs[index].assignees.isEmpty else { return }
        book.jobs[index].assignees = [person.id]
        app.saveProperty(book)
    }
}

private struct ManagedJobDetail: View {
    var jobID: String
    var say: (String) -> String
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss

    private var job: ServiceJob? {
        app.propertyBook.jobs.first { $0.id == jobID }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let job {
                        Text(say(job.title))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(palette.ink)
                        Text(say(place(job)))
                            .font(.subheadline)
                            .foregroundStyle(palette.secondary)
                        Text(say(job.done ? "Done" : "Taken"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.ink)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
            }
            .background(palette.canvas)
            .navigationTitle(say("Posting"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .toolbarColorScheme(palette == .dark ? .dark : .light, for: .navigationBar)
            .safeAreaInset(edge: .bottom) {
                if let job {
                    Button {
                        toggle(job)
                    } label: {
                        Text(say(job.done ? "Undo" : "Done"))
                            .font(.body.weight(.semibold))
                            .foregroundStyle(job.done ? palette.ink : palette.onInverse)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(job.done ? palette.fill : palette.inverse, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
                    .background(palette.canvas)
                }
            }
        }
        .presentationDetents([.large])
        .presentationBackground(palette.canvas)
        .presentationDragIndicator(.visible)
    }

    private func place(_ job: ServiceJob) -> String {
        if !job.unitID.isEmpty { return app.propertyBook.unitNumber(job.unitID) }
        return "All units"
    }

    private func toggle(_ job: ServiceJob) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        var book = app.propertyBook
        guard let index = book.jobs.firstIndex(where: { $0.id == job.id }) else { return }
        book.jobs[index].done.toggle()
        app.saveProperty(book)
    }
}

private struct ManagedDock: View {
    @Binding var section: ManagedSection
    var label: (String) -> String
    @Environment(\.palette) private var palette

    static let barHeight: CGFloat = 56
    static let screenGap: CGFloat = 21

    private var items: [(ManagedSection, String, String)] {
        [(.dashboard, "Dashboard", "square.grid.2x2"), (.jobs, "Jobs", "briefcase")]
    }

    var body: some View {
        ZStack {
            DockGlass()
            HStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    let on = section == item.0
                    Button {
                        section = item.0
                    } label: {
                        Image(systemName: item.2)
                            .font(.system(size: 22, weight: .semibold))
                            .symbolVariant(on ? .fill : .none)
                            .foregroundStyle(on ? palette.ink : palette.tertiary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(label(item.1))
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.barHeight)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(palette == .dark ? 0.35 : 0.08), radius: 12, y: 4)
    }
}

private struct ManagedWorkerProfile: View {
    var name: String
    var trade: String
    @Environment(AppModel.self) private var app
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name.isEmpty ? "Worker" : name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(palette.ink)
                    Text(trade.isEmpty ? "Managed worker" : trade)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .padding(22)
                Spacer()
            }
            .background(palette.canvas)
            .safeAreaInset(edge: .bottom) {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    dismiss()
                    Task {
                        try? await Task.sleep(for: .milliseconds(280))
                        app.logOut()
                    }
                } label: {
                    Text("Log out")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(palette.fill, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 6)
                .background(palette.canvas)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(palette.canvas)
        .presentationDragIndicator(.visible)
    }
}
