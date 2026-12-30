import SwiftUI
import UIKit
import PhotosUI
import UniformTypeIdentifiers
import ScopeReceiptCore

struct JobEditorView: View {
    let store: JobStore
    let initial: JobRecord
    let isNew: Bool
    private let startingPointLabel: String?
    @Environment(\.dismiss) private var dismiss
    @State private var draft: ScopeDraft
    @State private var originalInput: String
    @State private var extraInput: String
    @State private var minuteInput: String
    @State private var savedDraft: ScopeDraft
    @State private var savedOriginal: String
    @State private var savedExtra: String
    @State private var savedMinutes: String
    @State private var photoSelection: PhotosPickerItem?
    @State private var showCamera = false
    @State private var showFiles = false
    @State private var showDiscard = false
    @State private var showReview = false
    @State private var showExample = false
    @State private var error: ErrorMessage?
    @State private var progressText = ""
    @State private var libraryTask: Task<Void, Never>?
    @State private var saveFeedback = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(store: JobStore, initial: JobRecord, isNew: Bool, startingDraft: ScopeDraft? = nil, startingPointLabel: String? = nil) {
        self.store = store; self.initial = initial; self.isNew = isNew
        self.startingPointLabel = startingPointLabel
        let draft = startingDraft ?? initial.draft
        _draft = State(initialValue: draft)
        _savedDraft = State(initialValue: draft)
        let original = draft.originalQuote?.inputString ?? ""
        let extra = draft.extraCharge?.inputString ?? ""
        let minutes = String(draft.extraMinutes)
        _originalInput = State(initialValue: original); _savedOriginal = State(initialValue: original)
        _extraInput = State(initialValue: extra); _savedExtra = State(initialValue: extra)
        _minuteInput = State(initialValue: minutes); _savedMinutes = State(initialValue: minutes)
    }

    private var dirty: Bool { draft != savedDraft || originalInput != savedOriginal || extraInput != savedExtra || minuteInput != savedMinutes }
    private var job: JobRecord? { store.jobs.first { $0.id == initial.id } }
    private var importing: Bool { store.importJobID == initial.id }
    private var canAddPhoto: Bool { draft.photos.count + (job?.pendingImports.count ?? 0) < 6 && !store.isImporting }

    var body: some View {
        Form {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    ReceiptBrandMark(size: 36)
                    VStack(alignment: .leading, spacing: 4) {
                        Label("Local-only draft", systemImage: "iphone").font(.subheadline.weight(.medium))
                        Text("Record the scope, not access codes or unnecessary personal details.")
                            .font(.footnote).foregroundStyle(.secondary)
                            .lineSpacing(ReceiptTypography.bodyLeading)
                    }
                }
                .padding(.vertical, 2)
                if let startingPointLabel {
                    Notice(
                        title: "Fresh request from \(startingPointLabel)",
                        detail: "Only original-scope and exclusions text was copied. Reference, customer, arrival details, extra work, prices, timing, photos and history start blank. Review every copied line before saving.",
                        symbol: "doc.on.doc"
                    )
                    .padding(.vertical, 4)
                    .accessibilityIdentifier("editor.starting-point.notice")
                }
            }
            Section("Job") {
                ReceiptInput(title: "Job reference", prompt: "Required before freezing", text: $draft.reference, limit: 80, identifier: "editor.reference")
                    .textInputAutocapitalization(.characters)
                    .accessibilityHint("Required to freeze. Up to 80 characters.")
                ReceiptInput(title: "Customer display name (optional)", prompt: "Use only the name you need", text: $draft.customerName, limit: 160, identifier: "editor.customer")
                    .textContentType(.nickname)
            }
            Section {
                scopeField("Original scope", prompt: "What was included in the original quote?", text: $draft.baseline, limit: 4_000, identifier: "editor.original-scope")
                amountField("Original quoted total (USD)", text: $originalInput, identifier: "editor.original-amount")
            } header: { Text("1 · Preserve the original quote") }
                footer: { Text("USD only, up to 100,000.00. Use digits with up to two decimal places; grouping like 1,000.00 is accepted. This is a quoted amount, not a tax calculation or invoice.") }
            Section {
                scopeField("Unexpected condition", prompt: "What changed on arrival?", text: $draft.unexpectedCondition, limit: 4_000, identifier: "editor.condition")
            } header: { Text("2 · What changed on arrival?") }
            photosSection
            Section {
                scopeField("Additional work", prompt: "Describe only the extra work", text: $draft.extraWork, limit: 2_000, identifier: "editor.extra-work")
                amountField("Additional price (USD)", text: $extraInput, identifier: "editor.extra-amount")
                ReceiptInput(title: "Estimated additional minutes", prompt: "0–1,440 whole minutes", text: $minuteInput, identifier: "editor.extra-minutes")
                    .keyboardType(.numberPad)
                    .accessibilityHint("Whole minutes from zero to 1,440. An estimate, not a guarantee.")
                switch revisedQuoteState {
                case .valid(let total):
                    QuotedAmount(label: "Revised quoted total", amount: total, emphasized: true).padding(.vertical, 8)
                case .invalid(let message):
                    Label(message, systemImage: "exclamationmark.circle")
                        .font(.footnote).foregroundStyle(ReceiptDesign.danger)
                        .padding(.vertical, 4)
                        .accessibilityIdentifier("editor.total.problem")
                case .unavailable:
                    EmptyView()
                }
            } header: { Text("3 · Choice A — add the work") }
            Section {
                scopeField("Original-scope exclusions", prompt: "What will remain excluded?", text: $draft.exclusions, limit: 2_000, identifier: "editor.exclusions")
                if let original = try? Money.parse(originalInput) { QuotedAmount(label: "Keep the original quoted total", amount: original) }
            } header: { Text("4 · Choice B — keep original scope") }
                footer: { Text("Spell out what will not be done. Silence is not consent; a saved or exported request does not authorize extra work.") }
            if isNew && initial.versions.isEmpty {
                Section {
                    Button("Use synthetic example") { showExample = true }
                        .accessibilityIdentifier("editor.example.open")
                } footer: { Text("Optional fictional oven example for testing. Never present example prices as a real quote.") }
            }
        }
        .listStyle(.insetGrouped)
        .disabled(importing)
        .scrollDismissesKeyboard(.interactively)
        .sensoryFeedback(.success, trigger: saveFeedback)
        .navigationTitle(isNew ? "New request" : "Edit draft")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") { if dirty { showDiscard = true } else { dismiss() } }
                    .disabled(importing).accessibilityIdentifier("editor.close")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save draft") { save() }.disabled(importing)
                    .accessibilityIdentifier("editor.save")
            }
            ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { hideKeyboard() } }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if importing {
                    ProgressView(progressText.isEmpty ? "Preparing photo… Keep this app open." : progressText)
                        .font(.subheadline).padding(.vertical, 8)
                    if store.canCancelPhotoLoad {
                        Button("Cancel photo load") { libraryTask?.cancel(); store.cancelPhotoLoad(); photoSelection = nil }
                            .frame(minHeight: 44)
                    }
                } else {
                    Label(job == nil ? "Not saved yet" : (dirty ? "Unsaved changes" : "Saved on this device"),
                          systemImage: job == nil || dirty ? "pencil" : "checkmark.circle")
                        .font(.footnote).foregroundStyle(job == nil || dirty ? Color.secondary : ReceiptDesign.accent)
                        .contentTransition(.opacity)
                        .animation(ReceiptMotion.resolve(ReceiptMotion.quick, reduceMotion: reduceMotion), value: dirty)
                        .accessibilityIdentifier("editor.save-state")
                    Button {
                        if save() { showReview = true }
                    } label: { Label("Review & freeze", systemImage: "doc.text.magnifyingglass").frame(maxWidth: .infinity) }
                        .buttonStyle(ReceiptPrimaryButtonStyle())
                        .accessibilityIdentifier("editor.review")
                }
            }.receiptBottomBar()
        }
        .interactiveDismissDisabled(dirty || importing)
        .confirmationDialog("Discard unsaved edits?", isPresented: $showDiscard, titleVisibility: .visible) {
            Button("Discard unsaved edits", role: .destructive) { dismiss() }
                .accessibilityIdentifier("editor.discard.confirm")
        } message: { Text("The last explicitly saved draft and any completed photo imports will stay on this device.") }
        .confirmationDialog("Fill with a fictional example?", isPresented: $showExample, titleVisibility: .visible) {
            Button("Use synthetic example") { fillExample() }
                .accessibilityIdentifier("editor.example.confirm")
        } message: { Text("Replaces scope and amount fields, not selected photos. These are made-up prices, not advice.") }
        .alert(item: $error) { item in Alert(title: Text(item.title), message: Text(item.detail), dismissButton: .default(Text("Keep editing"))) }
        .onChange(of: photoSelection) { _, selection in
            guard let selection else { return }
            importLibrary(selection)
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker { result in
                showCamera = false
                switch result {
                case .success(let url): importLocal(url, origin: .camera, removeAfter: true)
                case .failure(let failure): error = ErrorMessage(failure, title: "Camera did not import a photo")
                }
            }.ignoresSafeArea()
        }
        .fileImporter(isPresented: $showFiles, allowedContentTypes: [.jpeg, .png, .heic], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls): if let first = urls.first { importLocal(first, origin: .files, removeAfter: false) }
            case .failure(let failure): error = ErrorMessage(failure, title: "File not imported")
            }
        }
        .sheet(isPresented: $showReview) { NavigationStack { ReviewView(store: store, jobID: initial.id) } }
    }

    private var photosSection: some View {
        Section {
            ForEach(Array(draft.photos.enumerated()), id: \.element.id) { index, photo in
                VStack(alignment: .leading, spacing: 12) {
                    if let asset = job?.media.first(where: { $0.id == photo.assetID }) {
                        PhotoPreview(asset: asset, root: store.mediaFiles.root)
                    }
                    ReceiptInput(title: "Photo \(index + 1) caption", prompt: "Describe what matters for this scope", text: $draft.photos[index].caption, lines: 1...5, limit: 500, identifier: "editor.photo.\(photo.id).caption")
                    HStack(spacing: 16) {
                        Button("Move up", systemImage: "arrow.up") { draft.photos.swapAt(index, index - 1) }
                            .labelStyle(.iconOnly).disabled(index == 0).frame(minWidth: 44, minHeight: 44)
                            .accessibilityLabel("Move photo \(index + 1) up")
                        Button("Move down", systemImage: "arrow.down") { draft.photos.swapAt(index, index + 1) }
                            .labelStyle(.iconOnly).disabled(index + 1 == draft.photos.count).frame(minWidth: 44, minHeight: 44)
                            .accessibilityLabel("Move photo \(index + 1) down")
                        Spacer()
                        Button("Remove selection", systemImage: "minus.circle") { draft.photos.remove(at: index) }
                            .font(.subheadline).frame(minHeight: ReceiptDesign.controlHeight)
                            .accessibilityLabel("Remove photo \(index + 1) selection")
                    }.buttonStyle(.borderless)
                }.padding(.vertical, 8)
            }
            if let pending = job?.pendingImports {
                ForEach(pending) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Label(item.failure ?? "Photo import pending", systemImage: "exclamationmark.triangle").font(.subheadline)
                            .accessibilityLabel(item.failure ?? "Photo import pending")
                        Button("Dismiss failed selection") {
                            do { try store.dismissImport(jobID: initial.id, importID: item.id) }
                            catch { self.error = ErrorMessage(error) }
                        }.disabled(store.isImporting)
                    }
                }
            }
            PhotosPicker(selection: $photoSelection, matching: .images, preferredItemEncoding: .current) {
                Label("Choose one photo", systemImage: "photo.on.rectangle")
            }.disabled(!canAddPhoto).accessibilityIdentifier("editor.photos.choose")
            Button("Take a photo", systemImage: "camera") {
                if save() { showCamera = true }
            }.disabled(!canAddPhoto).accessibilityIdentifier("editor.photos.camera")
            Button("Import image file", systemImage: "folder") { if save() { showFiles = true } }.disabled(!canAddPhoto)
                .accessibilityIdentifier("editor.photos.files")
            if !canAddPhoto && !store.isImporting {
                Text("Six photos or pending selections are already selected. Remove or dismiss one to add another.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        } header: { Text("Selected photos · \(draft.photos.count) of 6") }
            footer: { Text("Only these photos go into this version. JPEG, PNG or HEIC still images; 20 MiB and 40 megapixels maximum. Cloud-only photos may fail offline. Imported source bytes may retain metadata; exports use stripped share copies. Remove private details before importing.") }
    }

    private func scopeField(_ title: String, prompt: String, text: Binding<String>, limit: Int, identifier: String) -> some View {
        ReceiptInput(title: title, prompt: prompt, text: text, lines: 3...10, limit: limit, identifier: identifier)
    }

    private func amountField(_ title: String, text: Binding<String>, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ReceiptInput(title: title, prompt: "0.00", text: text, identifier: identifier)
                .keyboardType(.decimalPad).monospacedDigit()
            if let problem = amountProblem(text.wrappedValue) {
                Label(problem, systemImage: "exclamationmark.circle")
                    .font(.footnote).foregroundStyle(ReceiptDesign.danger)
            }
        }
    }

    private func amountProblem(_ text: String) -> String? {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        do { _ = try Money.parse(text); return nil }
        catch { return error.localizedDescription }
    }

    private enum RevisedQuoteState {
        case unavailable
        case valid(Money)
        case invalid(String)
    }

    private var revisedQuoteState: RevisedQuoteState {
        guard let original = try? Money.parse(originalInput),
              let extra = try? Money.parse(extraInput) else {
            return .unavailable
        }
        do {
            return .valid(try original.adding(extra))
        } catch {
            return .invalid(error.localizedDescription)
        }
    }

    @discardableResult private func save() -> Bool {
        do {
            var candidate = draft
            candidate.originalQuote = originalInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : try Money.parse(originalInput)
            candidate.extraCharge = extraInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : try Money.parse(extraInput)
            guard !minuteInput.isEmpty, minuteInput.utf8.allSatisfy({ (48...57).contains($0) }), let minutes = Int(minuteInput) else {
                throw ScopeError.invalid("Use whole estimated minutes from zero to 1,440.")
            }
            candidate.extraMinutes = minutes
            try candidate.validateForSave()
            if job == nil { var fresh = initial; fresh.draft = candidate; try store.save(fresh) }
            else { try store.saveDraft(candidate, jobID: initial.id) }
            draft = candidate; savedDraft = candidate
            savedOriginal = originalInput; savedExtra = extraInput; savedMinutes = minuteInput
            saveFeedback += 1
            hideKeyboard()
            return true
        } catch { self.error = ErrorMessage(error, title: "Draft not saved"); return false }
    }

    private func importLibrary(_ selection: PhotosPickerItem) {
        guard save() else { photoSelection = nil; return }
        do {
            let pending = try store.beginImport(jobID: initial.id, origin: .photoLibrary)
            progressText = "Loading selected photo… Cloud assets may need a connection."
            libraryTask = Task { @MainActor in
                do {
                    guard let file = try await selection.loadTransferable(type: ImportedPhotoFile.self) else {
                        throw ScopeError.missing("The selected image could not be loaded. Try a local still image or the file importer.")
                    }
                    defer { try? FileManager.default.removeItem(at: file.url) }
                    try Task.checkCancellation()
                    progressText = "Preparing protected photo files…"
                    try await store.importFile(file.url, pending: pending)
                    synchronizePhotos()
                } catch {
                    if !Task.isCancelled { store.failImport(pending, error: error); self.error = ErrorMessage(error, title: "Photo not imported") }
                }
                if !Task.isCancelled { progressText = ""; photoSelection = nil }
            }
        } catch { self.error = ErrorMessage(error, title: "Photo not imported"); photoSelection = nil }
    }

    private func importLocal(_ url: URL, origin: MediaOrigin, removeAfter: Bool) {
        guard save() else { if removeAfter { try? FileManager.default.removeItem(at: url) }; return }
        do {
            let pending = try store.beginImport(jobID: initial.id, origin: origin)
            progressText = "Preparing protected photo files…"
            Task { @MainActor in
                let access = url.startAccessingSecurityScopedResource()
                defer {
                    if access { url.stopAccessingSecurityScopedResource() }
                    if removeAfter { try? FileManager.default.removeItem(at: url) }
                    progressText = ""
                }
                do { try await store.importFile(url, pending: pending); synchronizePhotos() }
                catch { self.error = ErrorMessage(error, title: "Photo not imported") }
            }
        } catch { if removeAfter { try? FileManager.default.removeItem(at: url) }; self.error = ErrorMessage(error, title: "Photo not imported") }
    }

    private func synchronizePhotos() {
        guard let saved = job?.draft else { return }
        draft = saved; savedDraft = saved
    }
    private func hideKeyboard() { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
    private func fillExample() {
        if draft.reference.isEmpty { draft.reference = "SYNTHETIC-027" }
        draft.customerName = "Sample customer"
        draft.baseline = "Move-out clean; oven interior is not included in the original quote."
        draft.unexpectedCondition = "Oven buildup requires additional work beyond the original scope."
        draft.extraWork = "Clean the oven interior."
        draft.exclusions = "Oven interior remains excluded."
        originalInput = "220.00"; extraInput = "45.00"; minuteInput = "30"
    }
}
