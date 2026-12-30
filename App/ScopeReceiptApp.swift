import SwiftUI
import UIKit

@main
struct ScopeReceiptApp: App {
    @State private var store: JobStore?
    @State private var startupError: String?
    @State private var showHelp = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if let store { JobsView(store: store) }
                else if let startupError {
                    NavigationStack {
                        ContentUnavailableView {
                            Label("Your records were not reset", systemImage: "externaldrive.badge.exclamationmark")
                        } description: {
                            Text("Unlock this device and check available storage, then retry. \(startupError)")
                        } actions: {
                            Button("Retry opening records", action: open).buttonStyle(ReceiptPrimaryButtonStyle())
                            Button("Help & privacy") { showHelp = true }
                                .buttonStyle(ReceiptSecondaryButtonStyle())
                        }
                        .navigationTitle("ScopeReceipt")
                    }
                } else {
                    VStack(spacing: 16) {
                        ReceiptBrandMark(size: 56)
                        ProgressView("Opening local records…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))
                }
            }
            .tint(ReceiptDesign.accent)
            .task { if store == nil { open() } }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    if store == nil { open() } else { store?.reconcile() }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in
                if store == nil { open() } else { store?.reconcile() }
            }
            .sheet(isPresented: $showHelp) { HelpView() }
        }
    }

    private func open() {
        do { store = try AppStorageFactory.makeStore(); startupError = nil }
        catch { startupError = error.localizedDescription }
    }
}
