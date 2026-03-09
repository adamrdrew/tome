import SwiftUI
import UIKit

/// Wraps UIPageViewController with .pageCurl transition for book-like page turning.
struct PageCurlView: UIViewControllerRepresentable {
    let pageCount: Int
    @Binding var currentPage: Int
    let onPageTurnStarted: (() -> Void)?
    let onCenterTapped: (() -> Void)?
    let pageContent: (Int) -> AnyView

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let pvc = UIPageViewController(
            transitionStyle: .pageCurl,
            navigationOrientation: .horizontal,
            options: [.spineLocation: UIPageViewController.SpineLocation.min.rawValue]
        )
        pvc.dataSource = context.coordinator
        pvc.delegate = context.coordinator
        pvc.isDoubleSided = false

        if let initial = context.coordinator.viewController(for: currentPage) {
            pvc.setViewControllers([initial], direction: .forward, animated: false)
        }

        return pvc
    }

    func updateUIViewController(_ pvc: UIPageViewController, context: Context) {
        context.coordinator.parent = self

        // Only update if the page changed externally (e.g. scrubber)
        guard let current = pvc.viewControllers?.first as? PageHostingController,
              current.pageIndex != currentPage
        else { return }

        let direction: UIPageViewController.NavigationDirection =
            currentPage > current.pageIndex ? .forward : .reverse

        if let vc = context.coordinator.viewController(for: currentPage) {
            pvc.setViewControllers([vc], direction: direction, animated: true)
        }
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate, UIGestureRecognizerDelegate {
        var parent: PageCurlView

        init(_ parent: PageCurlView) {
            self.parent = parent
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let window = gesture.view?.window else { return }
            let location = gesture.location(in: window)
            let screenWidth = window.bounds.width
            let third = screenWidth / 3
            // Only fire for taps in the center third of the screen
            if location.x > third && location.x < third * 2 {
                parent.onCenterTapped?()
            }
        }

        // Allow our tap gesture to work alongside UIPageViewController's built-in gestures
        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            true
        }

        func viewController(for index: Int) -> PageHostingController? {
            guard index >= 0, index < parent.pageCount else { return nil }
            let view = parent.pageContent(index)
            let hc = PageHostingController(rootView: AnyView(view))
            hc.pageIndex = index
            hc.view.backgroundColor = .clear

            let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
            tap.delegate = self
            tap.cancelsTouchesInView = false
            hc.view.addGestureRecognizer(tap)

            return hc
        }

        // MARK: DataSource

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerBefore viewController: UIViewController
        ) -> UIViewController? {
            guard let hc = viewController as? PageHostingController else { return nil }
            return self.viewController(for: hc.pageIndex - 1)
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerAfter viewController: UIViewController
        ) -> UIViewController? {
            guard let hc = viewController as? PageHostingController else { return nil }
            return self.viewController(for: hc.pageIndex + 1)
        }

        // MARK: Delegate

        func pageViewController(
            _ pageViewController: UIPageViewController,
            willTransitionTo pendingViewControllers: [UIViewController]
        ) {
            parent.onPageTurnStarted?()
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool
        ) {
            guard completed,
                  let hc = pageViewController.viewControllers?.first as? PageHostingController
            else { return }
            parent.currentPage = hc.pageIndex
        }
    }
}

/// UIHostingController subclass that carries a page index.
final class PageHostingController: UIHostingController<AnyView> {
    var pageIndex: Int = 0
}
