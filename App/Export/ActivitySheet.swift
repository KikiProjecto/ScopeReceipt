import SwiftUI
import UIKit

@MainActor
struct ActivitySheet: UIViewControllerRepresentable {
    let items: [URL]
    let completion: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(completion: completion) }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { [weak coordinator = context.coordinator] _, _, _, _ in
            // Ignore activity type, completed, returned items and error: none establishes delivery,
            // reading or a customer decision. UIKit's callback is safely relayed to our UI actor.
            Task { @MainActor in coordinator?.finish() }
        }
        if let popover = controller.popoverPresentationController {
            popover.sourceView = controller.view
            popover.sourceRect = CGRect(x: controller.view.bounds.midX, y: controller.view.bounds.midY, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {
        context.coordinator.completion = completion
    }

    static func dismantleUIViewController(_ controller: UIActivityViewController, coordinator: Coordinator) {
        // Also cover interactive dismissal; finish() is idempotent if UIKit already called back.
        coordinator.finish()
        // Deliberately retain prepared URLs: an extension can finish reading after dismissal.
        // Parent purges them at next launch or removes the owning job's export directory.
    }

    @MainActor
    final class Coordinator {
        var completion: () -> Void
        private var didFinish = false

        init(completion: @escaping () -> Void) { self.completion = completion }

        func finish() {
            guard !didFinish else { return }
            didFinish = true
            completion()
        }
    }
}
