//
//  SceneDelegate.swift
//  LoanProject
//

import UIKit

/// Composition root for the single window scene.
///
/// The app has no storyboard: the window, the root navigation controller and
/// the object graph (API client -> view model -> view controller) are all
/// created here so dependencies are explicit and injectable for testing.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = makeRootViewController()
        window.makeKeyAndVisible()
        self.window = window
    }

    private func makeRootViewController() -> UIViewController {
        let repository = RemoteLoanRepository()
        let listViewController = LoanListViewController(
            viewModel: LoanListViewModel(repository: repository)
        )
        return UINavigationController(rootViewController: listViewController)
    }
}
