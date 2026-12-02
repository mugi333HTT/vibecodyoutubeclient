import UIKit
import WebKit

/// Settings sheet: playback options, site data and information.
final class SettingsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    var onSettingsChanged: (() -> Void)?

    private let settings = AppSettings.shared
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    private enum ToggleKind: String {
        case skipAds = "toggle.skipAds"
        case backgroundPlayback = "toggle.backgroundPlayback"
        case desktopMode = "toggle.desktopMode"
    }

    private enum Row {
        case toggle(title: String, subtitle: String?, kind: ToggleKind, isOn: Bool)
        case action(title: String, subtitle: String?, identifier: String)
        case info(title: String, value: String)
    }

    private var sections: [(title: String, rows: [Row])] = []

    private static var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        title = "Настройки"
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done,
            target: self,
            action: #selector(closeSettings)
        )
        configureTableView()
        buildRows()
    }

    private func configureTableView() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .systemGroupedBackground
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 64.0
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func buildRows() {
        sections = [
            (title: "Воспроизведение", rows: [
                .toggle(
                    title: "Пропускать рекламу",
                    subtitle: "Скрывает баннеры и пытается автоматически пропускать рекламные вставки. Работает не всегда.",
                    kind: .skipAds,
                    isOn: settings.skipAds
                ),
                .toggle(
                    title: "Фоновое воспроизведение",
                    subtitle: "Продолжает воспроизведение, когда приложение свёрнуто.",
                    kind: .backgroundPlayback,
                    isOn: settings.backgroundPlayback
                )
            ]),
            (title: "Сайт", rows: [
                .toggle(
                    title: "Полная версия сайта",
                    subtitle: "Загружает десктопную версию youtube.com вместо мобильной.",
                    kind: .desktopMode,
                    isOn: settings.desktopMode
                ),
                .action(
                    title: "Открыть в Safari",
                    subtitle: "Запускает мобильный YouTube в браузере.",
                    identifier: "action.openSafari"
                )
            ]),
            (title: "Данные", rows: [
                .action(
                    title: "Очистить кэш и cookies",
                    subtitle: "Удаляет локальные данные сайта, в том числе данные входа.",
                    identifier: "action.clearData"
                )
            ]),
            (title: "О приложении", rows: [
                .info(title: "Версия", value: SettingsViewController.appVersion),
                .action(
                    title: "Сбросить настройки",
                    subtitle: nil,
                    identifier: "action.reset"
                ),
                .action(
                    title: "О приложении",
                    subtitle: "Неофициальный клиент, не связан с YouTube.",
                    identifier: "action.about"
                )
            ])
        ]
        tableView.reloadData()
    }

    // MARK: - UITableViewDataSource

    func numberOfSections(in tableView: UITableView) -> Int {
        return sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return sections[section].rows.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return sections[section].title
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = sections[indexPath.section].rows[indexPath.row]
        switch row {
        case let .toggle(title, subtitle, kind, isOn):
            let cell = makeCell(style: .subtitle)
            cell.textLabel?.text = title
            cell.detailTextLabel?.text = subtitle
            cell.selectionStyle = .none
            let toggle = UISwitch()
            toggle.isOn = isOn
            toggle.accessibilityIdentifier = kind.rawValue
            toggle.addTarget(self, action: #selector(toggleValueChanged(_:)), for: .valueChanged)
            cell.accessoryView = toggle
            return cell

        case let .action(title, subtitle, identifier):
            let cell = makeCell(style: .subtitle)
            cell.textLabel?.text = title
            cell.detailTextLabel?.text = subtitle
            cell.accessibilityIdentifier = identifier
            cell.accessoryType = .disclosureIndicator
            return cell

        case let .info(title, value):
            let cell = makeCell(style: .value1)
            cell.textLabel?.text = title
            cell.detailTextLabel?.text = value
            cell.selectionStyle = .none
            return cell
        }
    }

    private func makeCell(style: UITableViewCell.CellStyle) -> UITableViewCell {
        let cell = UITableViewCell(style: style, reuseIdentifier: nil)
        cell.textLabel?.font = UIFont.preferredFont(forTextStyle: .body)
        cell.detailTextLabel?.font = UIFont.preferredFont(forTextStyle: .footnote)
        cell.detailTextLabel?.numberOfLines = 0
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard case let .action(_, _, identifier) = sections[indexPath.section].rows[indexPath.row] else {
            return
        }
        switch identifier {
        case "action.openSafari":
            openInSafari()
        case "action.clearData":
            clearWebsiteData()
        case "action.reset":
            resetSettings()
        case "action.about":
            showAbout()
        default:
            break
        }
    }

    // MARK: - Actions

    @objc private func closeSettings() {
        dismiss(animated: true, completion: nil)
    }

    @objc private func toggleValueChanged(_ sender: UISwitch) {
        guard let rawValue = sender.accessibilityIdentifier,
              let kind = ToggleKind(rawValue: rawValue) else { return }
        switch kind {
        case .skipAds:
            settings.skipAds = sender.isOn
        case .backgroundPlayback:
            settings.backgroundPlayback = sender.isOn
        case .desktopMode:
            settings.desktopMode = sender.isOn
        }
        onSettingsChanged?()
    }

    private func openInSafari() {
        guard let url = URL(string: "https://m.youtube.com/") else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    private func clearWebsiteData() {
        let dataStore = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        dataStore.removeData(ofTypes: types, modifiedSince: Date.distantPast) { [weak self] in
            DispatchQueue.main.async {
                self?.showAlert(title: "Готово", message: "Кэш и cookies удалены.")
                self?.onSettingsChanged?()
            }
        }
    }

    private func resetSettings() {
        settings.skipAds = false
        settings.backgroundPlayback = true
        settings.desktopMode = false
        buildRows()
        onSettingsChanged?()
        showAlert(title: "Готово", message: "Настройки сброшены.")
    }

    private func showAbout() {
        let message = """
        Неофициальный клиент YouTube для iOS 15+.
        Это приложение-оболочка вокруг мобильного сайта m.youtube.com.

        Не связано с Google LLC / YouTube.
        """
        showAlert(title: "О приложении", message: message)
    }

    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
