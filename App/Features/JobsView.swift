import SwiftUI
import ScopeReceiptCore

struct JobsView: View {
    let store: JobStore
    @State private var newJob: JobRecord?
    @State private var showHelp = false
    @State private var archived = false
    @State private var search = ""
    @State private var creatingJobID: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var visibleJobs: [JobRecord] {
        store.jobs.filter { job in
            job.isArchived == archived && (search.isEmpty || job.draft.reference.localizedStandardContains(search) || job.draft.customerName.localizedStandardContains(search))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if !store.recoveryMessages.isEmpty {
                    Section {
                        ForEach(Array(store.recoveryMessages.enumerated()), id: \.offset) { _, message in
                            Label {
                                Text(message).font(.subheadline).lineSpacing(ReceiptTypography.bodyLeading)
                            } icon: {
                                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(ReceiptDesign.warning)
                            }
                        }
                        Button("Retry recovery") { store.reconcile() }
                            .buttonStyle(ReceiptSecondaryButtonStyle())
                    } header: {
                        Text("Recovery needs attention")
                    }
                }
                Section {
                    Picker("Show jobs", selection: $archived) {
                        Text("Active").tag(false)
                        Text("Archived").tag(true)
                    }.pickerStyle(.segmented)
                        .accessibilityIdentifier("jobs.visibility")
                }
                if visibleJobs.isEmpty {
                    ContentUnavailableView {
                        Label(search.isEmpty ? (archived ? "No archived jobs" : "A clear choice, before extra work") : "No matching jobs", systemImage: "doc.text.image")
                    } description: {
                        Text(search.isEmpty
                             ? (archived ? "Archived jobs stay on this device. Open a job to return it to Active." : "Keep the original scope, arrival photos and two quoted options in one local record.")
                             : "Try another job reference or customer display name.")
                            .lineSpacing(ReceiptTypography.bodyLeading)
                    } actions: {
                        if !search.isEmpty {
                            Button("Clear search") { search = "" }
                                .buttonStyle(ReceiptSecondaryButtonStyle())
                                .accessibilityIdentifier("jobs.search.clear")
                        } else if archived {
                            Button("Show active jobs") { archived = false }
                                .buttonStyle(ReceiptSecondaryButtonStyle())
                                .accessibilityIdentifier("jobs.show-active")
                        } else {
                            Button("New request", action: beginNewRequest)
                                .buttonStyle(ReceiptPrimaryButtonStyle())
                                .accessibilityIdentifier("jobs.new.empty")
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else {
                    Section {
                        ForEach(visibleJobs) { job in
                            NavigationLink {
                                JobDetailView(store: store, jobID: job.id)
                            } label: {
                                jobRow(job)
                            }
                            .accessibilityIdentifier("jobs.row.\(job.id.uuidString)")
                        }
                    } footer: {
                        Text("Stored on this device. Frozen locally does not mean sent, read or approved.")
                            .font(.footnote)
                            .lineSpacing(ReceiptTypography.bodyLeading)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .animation(ReceiptMotion.resolve(ReceiptMotion.standard, reduceMotion: reduceMotion), value: visibleJobs.map(\.id))
            .navigationTitle("Jobs")
            .searchable(text: $search, prompt: "Reference or customer")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Help & privacy", systemImage: "questionmark.circle") { showHelp = true }
                        .labelStyle(.iconOnly)
                        .accessibilityLabel("Help & privacy")
                        .accessibilityIdentifier("jobs.help")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New request", systemImage: "plus", action: beginNewRequest)
                        .labelStyle(.iconOnly)
                        .accessibilityLabel("New request")
                        .accessibilityIdentifier("jobs.new.toolbar")
                }
            }
            .sheet(item: $newJob, onDismiss: revealCreatedRequest) { job in
                NavigationStack { JobEditorView(store: store, initial: job, isNew: true) }
            }
            .sheet(isPresented: $showHelp) { HelpView(store: store) }
        }
    }

    private func jobRow(_ job: JobRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(job.draft.reference.isEmpty ? "Untitled request" : job.draft.reference)
                .font(.headline)
                .lineLimit(2)
            if !job.draft.customerName.isEmpty {
                Text(job.draft.customerName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 8) {
                    status(job)
                    Spacer(minLength: 8)
                    updatedDate(job)
                }
                VStack(alignment: .leading, spacing: 6) {
                    status(job)
                    updatedDate(job)
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(rowLabel(job))
        .accessibilityHint("Opens the job detail.")
    }

    private func rowLabel(_ job: JobRecord) -> String {
        let title = job.draft.reference.isEmpty ? "Untitled request" : job.draft.reference
        let customer = job.draft.customerName.isEmpty ? "" : "\(job.draft.customerName), "
        return "\(title)\n\(customer)\(statusTitle(job)), updated \(job.updatedAt.formatted(date: .abbreviated, time: .omitted))."
    }

    private func statusTitle(_ job: JobRecord) -> String {
        if !job.pendingImports.isEmpty { return "photo needs attention" }
        if job.versions.isEmpty { return "draft" }
        return "\(job.versions.count) frozen versions"
    }

    private func updatedDate(_ job: JobRecord) -> some View {
        Text(job.updatedAt, style: .date)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }

    private func beginNewRequest() {
        let job = JobRecord()
        creatingJobID = job.id
        newJob = job
    }

    private func revealCreatedRequest() {
        defer { creatingJobID = nil }
        // A saved/imported new request is always active. Reveal it even if creation began
        // in Archived or a nonmatching search. Canceling an unsaved request keeps filters.
        guard let creatingJobID, store.jobs.contains(where: { $0.id == creatingJobID }) else { return }
        archived = false
        search = ""
    }

    private func status(_ job: JobRecord) -> some View {
        if !job.pendingImports.isEmpty {
            ReceiptStatusBadge(title: "Photo needs attention", symbol: "exclamationmark.triangle", tint: ReceiptDesign.warning)
        } else if job.versions.isEmpty {
            ReceiptStatusBadge(title: "Draft", symbol: "pencil")
        } else {
            ReceiptStatusBadge(title: "\(job.versions.count) frozen locally", symbol: "doc.on.doc", tint: ReceiptDesign.accent)
        }
    }
}
