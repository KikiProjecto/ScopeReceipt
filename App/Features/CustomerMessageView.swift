import SwiftUI
import ScopeReceiptCore

/// Resolve the specific frozen version again inside the sheet. If history changes
/// while it is visible, never substitute a different version for the one opened.
struct CustomerMessageView: View {
    let store: JobStore
    let jobID: UUID
    let versionID: UUID
    @Environment(\.dismiss) private var dismiss

    private var request: Result<CustomerRequest, Error> {
        Result { try CustomerRequest(job: store.record(jobID), versionID: versionID) }
    }

    var body: some View {
        NavigationStack {
            Group {
                switch request {
                case .success(let message):
                    CustomerMessagePreview(request: message)
                case .failure(let error):
                    ContentUnavailableView("Message unavailable", systemImage: "text.bubble",
                                           description: Text(error.localizedDescription))
                }
            }
            .navigationTitle("Customer message")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .accessibilityIdentifier("message.close")
                }
            }
        }
    }
}

/// Only the customer-facing string crosses the share boundary, not a job or export.
private struct CustomerMessagePreview: View {
    let request: CustomerRequest

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ReceiptDesign.contentSpacing) {
                Text("Text only · No photos or reply notes")
                    .font(.headline)
                Text("Check the wording for private details. Confirm the recipient and the full message in the app you choose.")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: request.text)
                    .font(.body)
                    .lineSpacing(ReceiptTypography.bodyLeading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("message.text")
                    .receiptCard()
                Text("Sharing does not record a reply or confirm delivery. Match the reply code before recording an outside reply.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(ReceiptDesign.cardPadding)
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom) {
            ShareLink(item: request.text) {
                Label("Share message", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(ReceiptPrimaryButtonStyle())
            .accessibilityIdentifier("message.share")
            .receiptBottomBar()
        }
    }
}
