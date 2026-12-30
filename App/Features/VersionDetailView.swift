import SwiftUI
import ScopeReceiptCore

struct VersionDetailView: View {
    let store: JobStore
    let jobID: UUID
    let versionID: UUID
    let showsClose: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var showingMessage = false
    @State private var reply = false
    @State private var exportOptions = false
    @State private var shareItem: ShareItem?
    @State private var exporting = false
    @State private var error: ErrorMessage?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var job: JobRecord? { store.jobs.first { $0.id == jobID } }
    private var version: ScopeVersion? { job?.versions.first { $0.id == versionID } }
    private var notes: [ExternalReplyNote] { job?.replyNotes.filter { $0.versionID == versionID } ?? [] }

    var body: some View {
        Group {
            if let version {
                List {
                    Section {
                        Notice(title: "Frozen locally", detail: "\(version.content.reference) · version \(version.number) · \(version.createdAt.deviceDisplay). Device-reported time. No remote approval service; export is not proof of delivery or consent.", symbol: "checkmark.seal")
                            .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                    }
                    Section("Customer message") {
                        Text(verbatim: version.replyCode)
                            .font(.headline.monospacedDigit())
                            .accessibilityLabel("Reply code: \(version.replyCode). Say this code when you ask the customer outside this app, and match it before recording any outside reply.")
                            .accessibilityIdentifier("version.reply-code")
                        if job?.versions.last?.id == version.id {
                            Button("Preview customer message", systemImage: "text.bubble") { showingMessage = true }
                                .disabled(exporting)
                                .accessibilityIdentifier("version.message")
                        } else {
                            Text("Earlier version. Open the latest frozen version for a new message.")
                                .font(.subheadline).foregroundStyle(.secondary)
                                .accessibilityIdentifier("version.earlier")
                        }
                    }
                    Section("Outside-reply notes") {
                        if notes.isEmpty {
                            Text("No outside reply recorded for this version.").foregroundStyle(.secondary)
                        }
                        ForEach(notes) { note in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(note.choice.title).font(.headline)
                                    Spacer(minLength: 8)
                                    ReceiptStatusBadge(title: "Operator-recorded", symbol: "person.fill", tint: .secondary)
                                }
                                Text(note.provenance).font(.subheadline).fontWeight(.semibold)
                                Text("\(note.channel.title) · \(note.recordedAt.deviceDisplay)").font(.caption).foregroundStyle(.secondary)
                                Text(note.note)
                                    .lineSpacing(ReceiptTypography.bodyLeading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .receiptCard(padding: 14)
                            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                            .listRowBackground(Color.clear)
                        }
                        Button("Record outside reply", systemImage: "note.text.badge.plus") { reply = true }
                            .accessibilityIdentifier("version.reply")
                    }
                    ScopeSummary(version: version, mediaRoot: store.mediaFiles.root)
                    Section {
                        Text("Notes are append-only operator records, not verified identity or remote decisions. To correct a note, append a clearly labeled correction. A new version starts without these notes.")
                            .font(.footnote).foregroundStyle(.secondary)
                            .lineSpacing(ReceiptTypography.bodyLeading)
                    }
                }
                .listStyle(.insetGrouped)
                .animation(ReceiptMotion.resolve(ReceiptMotion.standard, reduceMotion: reduceMotion), value: notes.map(\.id))
                .navigationTitle("Version \(version.number)")
                .navigationBarTitleDisplayMode(.inline)
                .safeAreaInset(edge: .bottom) {
                    Button { exportOptions = true } label: {
                        if exporting { ProgressView("Preparing export…").frame(maxWidth: .infinity) }
                        else { Label("Export exact version", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                    }.buttonStyle(ReceiptPrimaryButtonStyle()).disabled(exporting).receiptBottomBar()
                        .accessibilityIdentifier("version.export")
                }
                .confirmationDialog("Export \(version.content.reference) · version \(version.number)?", isPresented: $exportOptions, titleVisibility: .visible) {
                    Button("Prepare readable PDF") { prepare(version, pdf: true) }
                    Button("Prepare structured JSON") { prepare(version, pdf: false) }
                    if !version.photos.isEmpty { Button("Share selected image copies") { prepareImages(version) } }
                } message: {
                    Text("PDF and JSON include the job reference, customer display name, record IDs and any outside-reply notes. PDF also includes selected image copies; JSON references images but is not a restore archive. Review everything above before sharing. No delivery or approval is inferred from sharing.")
                }
            } else {
                ContentUnavailableView("Version unavailable", systemImage: "doc.questionmark", description: Text("Return to the job to open a retained version."))
            }
        }
        .toolbar {
            if showsClose { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() }.accessibilityIdentifier("version.close") } }
        }
        .sheet(isPresented: $reply) {
            NavigationStack { ReplyNoteView(store: store, jobID: jobID, versionID: versionID) }
        }
        .sheet(isPresented: $showingMessage) {
            CustomerMessageView(store: store, jobID: jobID, versionID: versionID)
        }
        .sheet(item: $shareItem) { item in ActivitySheet(items: item.urls, completion: {}) }
        .alert(item: $error) { item in Alert(title: Text(item.title), message: Text(item.detail), dismissButton: .default(Text("OK"))) }
    }

    private func prepare(_ version: ScopeVersion, pdf: Bool) {
        exporting = true
        // Yield once so the native progress state paints; UIKit rendering remains main-actor isolated.
        Task { @MainActor in
            await Task.yield()
            defer { exporting = false }
            do {
                let url = try pdf
                    ? ExportCoordinator.preparePDF(version: version, notes: notes, mediaRoot: store.mediaFiles.root, exportRoot: store.exportRoot)
                    : ExportCoordinator.prepareJSON(version: version, notes: notes, mediaRoot: store.mediaFiles.root, exportRoot: store.exportRoot)
                shareItem = ShareItem(urls: [url])
            } catch { self.error = ErrorMessage(error, title: "Export not prepared") }
        }
    }

    private func prepareImages(_ version: ScopeVersion) {
        do {
            let urls = try ImageExport.prepare(version: version, mediaFiles: store.mediaFiles, exportRoot: store.exportRoot)
            shareItem = ShareItem(urls: urls)
        } catch { self.error = ErrorMessage(error, title: "Image export not prepared") }
    }
}
