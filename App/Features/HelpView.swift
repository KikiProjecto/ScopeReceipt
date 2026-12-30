import SwiftUI

struct HelpView: View {
    var store: JobStore? = nil
    @State private var deleteAll = false
    @State private var error: ErrorMessage?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("Local-only Stage A") {
                    HStack(alignment: .top, spacing: 12) {
                        ReceiptBrandMark(size: 40)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ScopeReceipt")
                                .font(.headline)
                                .tracking(ReceiptTypography.titleTracking)
                            Text("Arrival scope choices, kept with their exact local version.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineSpacing(ReceiptTypography.bodyLeading)
                        }
                    }
                    .padding(.vertical, 4)
                    Text("ScopeReceipt helps you preserve two quoted scope choices before additional work. It does not schedule, invoice, collect payment or calculate tax.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                    Text("No remote approval service").font(.headline)
                    Text("Frozen, exported and operator-recorded are distinct. None means independently verified customer approval, proof of identity, legal enforceability or guaranteed payment. Silence is not consent.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                }
                Section("Privacy & device storage") {
                    Text("No account, analytics SDK, ad tracking or ScopeReceipt cloud synchronization. This version does not upload your job records to a ScopeReceipt server.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                    Text("Device backups may include app data under your device settings. Files use complete OS data protection; unlock the device before reading or exporting. Backup/restore behavior still requires supported-device verification.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                    Text("Import only photos you may use. Imported sources may retain private metadata; the separately generated JPEG share copies omit source EXIF/GPS. These are not certified camera originals. No markup/redaction tool is included.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                    Text("The system photo/file picker may download cloud-only assets. Offline operation cannot make those assets available. Camera, selected-photo and file access do not need contacts, location or microphone permission.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                }
                Section("Customer messages") {
                    Text("Open the latest frozen version and choose Preview customer message. Only the displayed scope text, quotes, time and reply code go to the share sheet. The job reference, customer name field, photos, captions and outside-reply notes stay out. Private details typed into scope fields are still visible.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                    Text("Check the recipient and full text before sending. Match the code to the frozen version before recording the reply yourself. A means add work; B means keep the original scope. Ask for clarification if the choice or version is unclear. The code does not verify anyone’s identity.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                }
                Section("Save, recover & export") {
                    Text("Tap Save draft before leaving. A failed save leaves your editing text on screen. Freeze after reviewing both options and all selected photos. Earlier versions never change.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                    Text("Photo imports are journaled. After interruption, open the job and recover or dismiss the pending selection, then select again. Missing or inaccessible files block freeze/export; they are not silently omitted. Do not delete/reinstall the app to fix a storage error.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                    Text("PDFs include readable text, job/customer identifiers, outside-reply notes and selected image copies. JSON includes structured job/customer fields, record IDs and outside-reply notes, but no image bytes; it is not a backup or promised restore format. Review private notes and identifiers before sharing. Reading and exporting local records do not require a subscription.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                    Text("Prepared exports remain inside this app until next launch or job deletion to let share destinations finish reading. Shared/downloaded copies are outside this app's control. Removing a draft photo selection does not erase retained job media; delete the job to remove all its local sources and versions.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                }
                Section("Delete intentionally") {
                    Text("Open a job, choose Job actions, then Delete job. Confirmation removes that job's drafts, frozen versions, imported sources, share copies and reply notes. Incomplete file cleanup is shown for retry. Deleting a job cannot erase copies already shared or provider/device backups immediately.")
                        .lineSpacing(ReceiptTypography.bodyLeading)
                }
                if let store {
                    Section("Device controls") {
                        Button("Retry file recovery") { store.reconcile() }
                            .buttonStyle(ReceiptSecondaryButtonStyle())
                        Button("Delete all local job data", role: .destructive) { deleteAll = true }
                            .disabled(store.jobs.isEmpty || store.isImporting)
                        if !store.recoveryMessages.isEmpty {
                            ForEach(Array(store.recoveryMessages.enumerated()), id: \.offset) { _, message in Text(message).font(.subheadline) }
                        }
                    } footer: { Text("Deletion cannot remove copies you already shared or erase device backups immediately. Failed cleanup remains visible for retry.") }
                }
                Section("Build status & support") {
                    Text("Stage A local experiment. Not a released commercial approval product. No hosting, paid services or billing configured.")
                    Text("If records cannot open: unlock, check storage, retry. Data is never reset automatically. Keep a separately exported copy of records you need. The project README contains native build and device-test gates; no external support service has been provisioned.")
                }
            }
            .listStyle(.insetGrouped)
            .confirmationDialog("Delete all local job data?", isPresented: $deleteAll, titleVisibility: .visible) {
                Button("Delete all local job data", role: .destructive) {
                    do { try store?.deleteAll() } catch { self.error = ErrorMessage(error, title: "Deletion not finished") }
                }
            } message: { Text("Permanently remove every job, draft, frozen version, imported photo, outside-reply note and prepared export from this app. Shared copies are not affected.") }
            .alert(item: $error) { item in Alert(title: Text(item.title), message: Text(item.detail), dismissButton: .default(Text("OK"))) }
            .navigationTitle("Help & privacy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
