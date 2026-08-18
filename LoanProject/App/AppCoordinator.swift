//
//  AppCoordinator.swift
//  LoanProject
//

import UIKit

/// Owns the navigation stack and builds each screen.
///
/// View controllers expose closures (`onSelectLoan`, `onSelectDocuments`)
/// instead of pushing directly, so no screen knows about the next one and each
/// can be presented on its own in isolation.
final class AppCoordinator {

    let navigationController: UINavigationController
    private let repository: LoanRepository

    init(repository: LoanRepository = RemoteLoanRepository()) {
        self.repository = repository
        self.navigationController = UINavigationController()
        navigationController.navigationBar.prefersLargeTitles = true
    }

    func start() {
        navigationController.setViewControllers([makeLoanList()], animated: false)
    }

    private func makeLoanList() -> UIViewController {
        let viewController = LoanListViewController(
            viewModel: LoanListViewModel(repository: repository)
        )
        viewController.onSelectLoan = { [weak self] loan in
            self?.showDetail(for: loan)
        }
        return viewController
    }

    private func showDetail(for loan: Loan) {
        let viewController = LoanDetailViewController(
            viewModel: LoanDetailViewModel(loan: loan)
        )
        viewController.onSelectDocuments = { [weak self] loan in
            self?.showDocuments(for: loan)
        }
        navigationController.pushViewController(viewController, animated: true)
    }

    private func showDocuments(for loan: Loan) {
        let viewController = LoanDocumentsViewController(
            viewModel: LoanDocumentsViewModel(loan: loan, repository: repository)
        )
        navigationController.pushViewController(viewController, animated: true)
    }
}
