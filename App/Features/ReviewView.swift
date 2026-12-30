import SwiftUI
import ScopeReceiptCore

struct ReviewView: View {
    let store: JobStore
    let jobID: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var preview: ScopeVersion?
    @State private var frozenID: UUID?
    @State private var failure: String?
    @State private var error: ErrorMessage?

    var body: some View {
        Group {
            if let frozenID {
                VersionDetailView(store: store, jobID: jobID, versionID: frozenID, showsClose: true)
            } else {
                Group {
                    if let preview {
                        List {
                            Section {
                                Notice(title: "Review the exact local record", detail: "Check the job reference, both options and every selected photo. Freezing keeps this version unchanged; it does not send it or record a customer decision.", symbol: "doc.text.magnifyingglass")
                                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                            }
                            ScopeSummary(version: preview, mediaRoot: store.mediaFiles.root)
                        }
                        .listStyle(.insetGrouped)
                    } else if let failure {
                        ContentUnavailableView {
                            Label("Draft needs attention", systemImage: "pencil.and.list.clipboard")
                        } description: { Text(failure) } actions: { Button("Return to draft") { dismiss() }.buttonStyle(ReceiptPrimaryButtonStyle())
                            .accessibilityIdentifier("review.return-to-draft") }
                    } else { ProgressView("Checking durable files…") }
                }
                .navigationTitle("Review version")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() }.accessibilityIdentifier("review.close") } }
                .safeAreaInset(edge: .bottom) {
                    if preview != nil {
                        Button {
                            do {
                                let latest = try store.record(jobID)
                                guard latest.draft == preview?.content else { throw ScopeError.invalid("The draft changed. Close and review the current draft before freezing.") }
                                frozenID = try store.freeze(jobID).id
                            } catch { self.error = ErrorMessage(error, title: "Version not frozen") }
                        } label: { Label("Freeze local version", systemImage: "doc.badge.plus").frame(maxWidth: .infinity) }
                            .buttonStyle(ReceiptPrimaryButtonStyle()).receiptBottomBar()
                            .accessibilityIdentifier("review.freeze")
                    }
                }
            }
        }
        .task {
            guard preview == nil, frozenID == nil else { return }
            do {
                var copy = try store.record(jobID)
                preview = try copy.freeze(assetExists: { store.mediaFiles.isDurable($0) })
            } catch { failure = error.localizedDescription }
        }
        .sensoryFeedback(.success, trigger: frozenID != nil)
        .alert(item: $error) { item in Alert(title: Text(item.title), message: Text(item.detail), dismissButton: .default(Text("OK"))) }
    }
}

struct ScopeSummary: View {
    let version: ScopeVersion
    let mediaRoot: URL
    var body: some View {
        Section("Job · version \(version.number)") {
            VStack(alignment: .leading, spacing: 4) {
                Text(version.content.reference)
                    .font(.title3.weight(.semibold))
                    .tracking(ReceiptTypography.titleTracking)
                    .fixedSize(horizontal: false, vertical: true)
                if !version.content.customerName.isEmpty {
                    Text(version.content.customerName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
        }
        Section("Original quote") {
            Text(version.content.baseline)
                .lineSpacing(ReceiptTypography.bodyLeading)
                .fixedSize(horizontal: false, vertical: true)
            QuotedAmount(label: "Original quoted total", amount: version.originalQuote)
        }
        Section("Unexpected condition") {
            Text(version.content.unexpectedCondition)
                .lineSpacing(ReceiptTypography.bodyLeading)
                .fixedSize(horizontal: false, vertical: true)
        }
        Section {
            QuoteOptionCard(
                letter: "A",
                title: "Add the work",
                description: version.content.extraWork,
                detail: "Additional \(version.extraCharge.formatted) · estimated \(version.content.extraMinutes) minutes",
                totalLabel: "Revised quoted total",
                total: version.revisedQuote
            )
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)

            QuoteOptionCard(
                letter: "B",
                title: "Keep the original scope",
                description: version.content.exclusions,
                detail: "No additional work",
                totalLabel: "Original quoted total",
                total: version.originalQuote
            )
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        } header: {
            Text("Compare both choices")
        } footer: {
            Text("Neither choice is selected or approved. Review the exact wording and total before freezing.")
                .lineSpacing(ReceiptTypography.bodyLeading)
        }
        Section {
            if version.photos.isEmpty {
                Text("No photos selected for this version.").foregroundStyle(.secondary)
            }
            ForEach(Array(version.photos.enumerated()), id: \.element.id) { index, photo in
                VStack(alignment: .leading, spacing: 8) {
                    Text("Photo \(index + 1)").font(.headline)
                    PhotoPreview(asset: photo.asset, root: mediaRoot)
                    if !photo.caption.isEmpty {
                        Text(photo.caption)
                            .lineSpacing(ReceiptTypography.bodyLeading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }.padding(.vertical, 8)
            }
        } header: { Text("Selected photos · \(version.photos.count)") }
            footer: { Text("Only these ordered photos and captions belong to this frozen version. Imported files and device times are not certified original evidence.") }
    }
}
