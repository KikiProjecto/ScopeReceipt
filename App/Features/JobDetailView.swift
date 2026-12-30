import SwiftUI
import ScopeReceiptCore

struct JobDetailView: View {
    let store: JobStore
    let jobID: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var review = false
    @State private var startSimilar = false
    @State private var deleting = false
    @State private var error: ErrorMessage?
    private var job: JobRecord? { store.jobs.first { $0.id == jobID } }

    var body: some View {
        Group {
            if let job {
                List {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(job.draft.reference.isEmpty ? "Untitled request" : job.draft.reference)
                                .font(.title2.weight(.semibold))
                                .tracking(ReceiptTypography.titleTracking)
                                .fixedSize(horizontal: false, vertical: true)
                            if !job.draft.customerName.isEmpty {
                                Text(job.draft.customerName)
                                    .font(.body)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            ReceiptStatusBadge(title: "Local-only record", symbol: "iphone", tint: ReceiptDesign.accent)
                                .padding(.top, 2)
                        }
                        .padding(.vertical, 4)
                    }
                    Section("Current draft") {
                        if job.draft.baseline.isEmpty {
                            Text("Add the original scope and both options.")
                                .foregroundStyle(.secondary)
                        } else {
                            Text(job.draft.baseline)
                                .lineLimit(4)
                                .lineSpacing(ReceiptTypography.bodyLeading)
                        }
                        Button("Edit draft", systemImage: "square.and.pencil") { editing = true }
                            .disabled(store.importJobID == jobID)
                        Button("Start similar request", systemImage: "doc.on.doc") { startSimilar = true }
                            .disabled(store.importJobID == jobID)
                            .accessibilityIdentifier("job.start-similar")
                        Button("Review & freeze", systemImage: "doc.badge.plus") { review = true }
                            .disabled(store.isImporting)
                    }
                    if !job.pendingImports.isEmpty {
                        Section("Photos need attention") {
                            ForEach(job.pendingImports) { item in
                                VStack(alignment: .leading, spacing: 8) {
                                    Label(item.failure ?? "Photo import pending", systemImage: "exclamationmark.triangle")
                                        .font(.subheadline)
                                        .foregroundStyle(ReceiptDesign.warning)
                                    Button("Dismiss failed selection", role: .destructive) {
                                        do { try store.dismissImport(jobID: jobID, importID: item.id) }
                                        catch { self.error = ErrorMessage(error) }
                                    }.disabled(store.isImporting)
                                }
                            }
                            Button("Retry recovery") { store.reconcile() }
                                .buttonStyle(ReceiptSecondaryButtonStyle())
                        }
                    }
                    Section("Frozen version history") {
                        if job.versions.isEmpty {
                            Text("No frozen versions yet.")
                                .foregroundStyle(.secondary)
                        }
                        ForEach(job.versions.reversed()) { version in
                            NavigationLink {
                                VersionDetailView(store: store, jobID: jobID, versionID: version.id, showsClose: false)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(alignment: .firstTextBaseline) {
                                        Text("Version \(version.number)").font(.headline)
                                        Spacer(minLength: 8)
                                        Text(version.revisedQuote.formatted)
                                            .font(.subheadline.weight(.semibold))
                                            .monospacedDigit()
                                            .foregroundStyle(ReceiptDesign.accent)
                                    }
                                    Text("Reply code: \(version.replyCode)")
                                        .font(.subheadline.monospacedDigit())
                                    Text(version.createdAt.deviceDisplay).font(.subheadline).foregroundStyle(.secondary)
                                    Text("Revised quote · \(version.revisedQuote.formatted)").font(.subheadline).monospacedDigit()
                                    Text(noteCount(for: version) == 0 ? "No outside reply recorded" : "\(noteCount(for: version)) operator-recorded reply note(s)")
                                        .font(.caption).foregroundStyle(.secondary)
                                }.padding(.vertical, 4)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel(versionRowLabel(version, noteCount(for: version)))
                            .accessibilityHint("Opens the frozen version.")
                            .accessibilityIdentifier("job.version.\(version.number)")
                        }
                    }
                    Section {
                        Text("Edits never rewrite a frozen version. Outside replies stay with the version you opened.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineSpacing(ReceiptTypography.bodyLeading)
                    }
                }
                .listStyle(.insetGrouped)
                .navigationTitle("Request")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button(job.isArchived ? "Unarchive job" : "Archive job", systemImage: "archivebox") {
                                do { try store.archive(jobID) } catch { self.error = ErrorMessage(error) }
                            }
                            Button("Delete job", systemImage: "trash", role: .destructive) { deleting = true }
                                .accessibilityIdentifier("job.delete.open")
                                .disabled(store.importJobID == jobID)
                        } label: { Label("Job actions", systemImage: "ellipsis.circle") }
                        .accessibilityIdentifier("job.actions")
                    }
                }
                .sheet(isPresented: $editing) { NavigationStack { JobEditorView(store: store, initial: job, isNew: false) } }
                .sheet(isPresented: $startSimilar) {
                    NavigationStack {
                        JobEditorView(
                            store: store,
                            initial: JobRecord(),
                            isNew: true,
                            startingDraft: job.draft.startingPointForNewJob(),
                            startingPointLabel: job.draft.reference.isEmpty ? "this request" : job.draft.reference
                        )
                    }
                }
                .sheet(isPresented: $review) { NavigationStack { ReviewView(store: store, jobID: jobID) } }
                .confirmationDialog("Delete this job and its local files?", isPresented: $deleting, titleVisibility: .visible) {
                    Button("Delete job", role: .destructive) {
                        do { try store.delete(jobID); dismiss() } catch { self.error = ErrorMessage(error) }
                    }.accessibilityIdentifier("job.delete.confirm")
                } message: { Text("\(job.draft.reference.isEmpty ? "Untitled request" : job.draft.reference). All drafts, frozen versions, photos and outside-reply notes will be removed from this app. Copies you already shared are not deleted.") }
            } else {
                ContentUnavailableView("Job unavailable", systemImage: "doc.questionmark", description: Text("Return to Jobs to open another record."))
            }
        }
        .alert(item: $error) { item in Alert(title: Text(item.title), message: Text(item.detail), dismissButton: .default(Text("OK"))) }
    }
}

private extension JobDetailView {
    func noteCount(for version: ScopeVersion) -> Int {
        job?.replyNotes.filter { $0.versionID == version.id }.count ?? 0
    }

    func versionRowLabel(_ version: ScopeVersion, _ notes: Int) -> String {
        let noteText = notes == 0 ? "No outside reply recorded." : String(notes) + " outside reply note(s) recorded."
        return "Version \(version.number), frozen \(version.createdAt.formatted(date: .abbreviated, time: .omitted)). Revised quote \(version.revisedQuote.formatted). Reply code \(version.replyCode). \(noteText)"
    }
}
