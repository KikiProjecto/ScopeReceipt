import SwiftUI
import ScopeReceiptCore

struct ReplyNoteView: View {
    let store: JobStore
    let jobID: UUID
    let versionID: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var choice: ReplyChoice?
    @State private var channel: ReplyChannel?
    @State private var replyCode = ""
    @State private var note = ""
    @State private var confirmed = false
    @State private var error: ErrorMessage?
    @State private var showDiscard = false
    @State private var saveFeedback = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var hasEdits: Bool { !replyCode.isEmpty || !note.isEmpty || choice != nil || channel != nil || confirmed }

    var body: some View {
        let job = try? store.record(jobID)
        let version = try? job?.frozenVersion(id: versionID)
        let exactCodeMatches = (try? job?.version(forReplyCode: replyCode, expectedVersionID: versionID)) != nil
        let canSave = choice != nil && channel != nil && confirmed && exactCodeMatches
            && !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && note.count <= 4_000
        Form {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    if let version {
                        HStack(alignment: .top, spacing: 12) {
                            ReceiptBrandMark(size: 36)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(version.content.reference)
                                    .font(.headline)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("Reply code: \(version.replyCode)")
                                    .font(.subheadline.weight(.semibold))
                                    .accessibilityIdentifier("reply.code")
                                Text("A · Add work: \(version.revisedQuote.formatted)\nB · Original scope: \(version.originalQuote.formatted)")
                                    .font(.subheadline)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    } else {
                        Notice(title: "Version unavailable", detail: "This note cannot be saved. Return to the job to check the retained versions.", symbol: "doc.questionmark")
                    }
                    Notice(title: "Not independently verified", detail: "You are recording what you heard or received outside this app. This does not create a remote customer approval.", symbol: "person.text.rectangle")
                }
                .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            }
            Section {
                ReceiptInput(
                    title: "Reply code from the customer message",
                    prompt: "Enter the exact code, for example V1-AB12CD34",
                    text: $replyCode,
                    identifier: "reply.code.input"
                )
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                if version != nil && !replyCode.isEmpty && !exactCodeMatches {
                    Label("Enter the exact reply code shown above. Partial or different-version codes are not accepted.", systemImage: "exclamationmark.circle")
                        .font(.footnote)
                        .foregroundStyle(ReceiptDesign.danger)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text("Match the frozen message")
            } footer: {
                Text("The code is an exact matching aid for this frozen version, not identity verification.")
            }
            Section("What did the outside reply say?") {
                Picker("Reported choice", selection: $choice) {
                    Text("Choose explicitly").tag(ReplyChoice?.none)
                    ForEach(ReplyChoice.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
                .accessibilityIdentifier("reply.choice")
                Picker("Reply channel", selection: $channel) {
                    Text("Choose channel").tag(ReplyChannel?.none)
                    ForEach(ReplyChannel.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
                .accessibilityIdentifier("reply.channel")
                ReceiptInput(title: "Your outside-reply note", prompt: "Record what you heard or received", text: $note, lines: 4...12, limit: 4_000, identifier: "reply.note")
            }
            Section {
                Toggle("I checked the job, exact version and both options", isOn: $confirmed)
                    .accessibilityIdentifier("reply.confirm-version")
            } footer: { Text("The device-recorded time will be saved. Notes cannot be rewritten; append a correction if needed. No contact details or message screenshots are required.") }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Outside reply")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { if hasEdits { showDiscard = true } else { dismiss() } }
                    .accessibilityIdentifier("reply.cancel")
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .sensoryFeedback(.success, trigger: saveFeedback)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if !canSave {
                    Text("Enter the exact reply code, choose a reply and channel, add a note, then confirm the exact version.")
                        .font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineSpacing(ReceiptTypography.bodyLeading)
                        .contentTransition(.opacity)
                }
                Button { saveNote(canSave: canSave) } label: {
                    Text("Save note").frame(maxWidth: .infinity)
                }
                    .buttonStyle(ReceiptPrimaryButtonStyle())
                    .disabled(!canSave)
                    .accessibilityIdentifier("reply.save")
            }
            .animation(ReceiptMotion.resolve(ReceiptMotion.quick, reduceMotion: reduceMotion), value: canSave)
            .receiptBottomBar()
        }
        .interactiveDismissDisabled(hasEdits)
        .confirmationDialog("Discard this unsaved note?", isPresented: $showDiscard, titleVisibility: .visible) {
            Button("Discard note", role: .destructive) { dismiss() }
                .accessibilityIdentifier("reply.discard.confirm")
        } message: { Text("No outside reply will be saved. The frozen version and earlier notes will stay unchanged.") }
        .alert(item: $error) { item in Alert(title: Text(item.title), message: Text(item.detail), dismissButton: .default(Text("Keep editing"))) }
    }

    private func saveNote(canSave: Bool) {
        guard canSave, let choice, let channel else { return }
        do {
            try store.addReply(jobID: jobID, versionID: versionID, replyCode: replyCode, choice: choice, channel: channel, note: note)
            saveFeedback += 1
            dismiss()
        } catch { self.error = ErrorMessage(error, title: "Note not saved") }
    }
}
