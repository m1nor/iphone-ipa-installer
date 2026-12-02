import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class Installer: ObservableObject {
    @Published private(set) var fileName: String?
    @Published private(set) var status = "Choose an IPA or open it from Finder."
    @Published private(set) var isInstalling = false
    @Published private(set) var isStopping = false
    @Published private(set) var logsURL: URL?
    private var queue: [URL] = []
    private var earlierFailures = 0
    private var quitOnSuccess = false
    private var process: Process?
    var onAssociatedSuccess: (() -> Void)?

    func open(_ urls: [URL], fromFinder: Bool = false) {
        guard !isStopping else { return }
        let files = urls.filter { $0.isFileURL && $0.pathExtension.lowercased() == "ipa" }
        guard !files.isEmpty else { return }
        queue.append(contentsOf: files)
        if !isInstalling {
            earlierFailures = 0
            quitOnSuccess = fromFinder
            installNext()
        }
    }

    func stop() {
        guard let process, process.isRunning, !isStopping else { return }
        queue.removeAll()
        isStopping = true
        status = "Stopping…"
        let pid = process.processIdentifier
        if getpgid(pid) == pid {
            kill(-pid, SIGTERM)
        } else {
            process.terminate()
        }
    }

    private func installNext() {
        guard !queue.isEmpty else { return }
        let url = queue.removeFirst()
        fileName = url.lastPathComponent
        status = "Checking the IPA and connected iPhone…"
        logsURL = nil
        isInstalling = true

        guard let script = Bundle.main.url(forResource: "iphone-ipa-installer", withExtension: nil) else {
            status = "The installer is missing from this copy of the app."
            finish(succeeded: false)
            return
        }
        let task = Process()
        let output = Pipe()
        task.executableURL = URL(fileURLWithPath: "/bin/bash")
        task.arguments = [script.path, "--", url.path]
        task.standardInput = FileHandle.nullDevice
        task.standardOutput = output
        task.standardError = output
        do {
            try task.run()
            process = task
        } catch {
            status = "Could not start the installer. \(error.localizedDescription)"
            finish(succeeded: false)
            return
        }

        let reader = output.fileHandleForReading
        DispatchQueue.global(qos: .userInitiated).async {
            Self.readOutput(from: reader) { line in
                DispatchQueue.main.async { self.show(line) }
            }
            task.waitUntilExit()
            let succeeded = task.terminationStatus == 0
            DispatchQueue.main.async { self.finish(succeeded: succeeded) }
        }
    }

    private nonisolated static func readOutput(from reader: FileHandle, onLine: (String) -> Void) {
        var pending = Data()
        while true {
            let chunk = reader.availableData
            if chunk.isEmpty { break }
            pending.append(chunk)
            while let newline = pending.firstIndex(of: 10) {
                onLine(String(decoding: pending[..<newline], as: UTF8.self))
                pending.removeSubrange(...newline)
            }
        }
        if !pending.isEmpty { onLine(String(decoding: pending, as: UTF8.self)) }
    }

    private func show(_ line: String) {
        guard !isStopping, !line.isEmpty else { return }
        let resultsMarker = "Results: "
        if line.hasPrefix(resultsMarker) {
            logsURL = URL(fileURLWithPath: String(line.dropFirst(resultsMarker.count)), isDirectory: true)
        } else if let results = line.range(of: " Results: ") {
            status = String(line[..<results.lowerBound])
        } else {
            status = line
        }
    }

    private func finish(succeeded: Bool) {
        let stopped = isStopping
        isInstalling = false
        isStopping = false
        process = nil
        if stopped {
            status = "Stopped. Check the iPhone if installation had already started."
        } else if !queue.isEmpty {
            if !succeeded { earlierFailures += 1 }
            installNext()
        } else if succeeded && earlierFailures == 0 && quitOnSuccess {
            onAssociatedSuccess?()
        } else if earlierFailures == 1 {
            status += "\nOne earlier IPA could not be installed."
        } else if earlierFailures > 1 {
            status += "\n\(earlierFailures) earlier IPAs could not be installed."
        }
    }
}

struct InstallerView: View {
    @ObservedObject var installer: Installer

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 48, height: 48)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(installer.fileName ?? "Install an IPA")
                        .font(.title2.weight(.semibold))
                        .textSelection(.enabled)
                    Text(installer.status)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if installer.isInstalling {
                ProgressView().progressViewStyle(.linear).accessibilityLabel("Installation in progress")
            }
            HStack {
                if let logs = installer.logsURL {
                    Button("Show Logs") { NSWorkspace.shared.open(logs) }
                }
                Spacer()
                if installer.isInstalling {
                    Button("Stop", action: installer.stop).disabled(installer.isStopping)
                }
                Button("Open IPA…", action: chooseFiles)
                    .keyboardShortcut("o", modifiers: .command)
                    .disabled(installer.isInstalling)
            }
        }
        .padding(24)
        .frame(minWidth: 480, idealWidth: 540, maxWidth: .infinity)
    }

    private func chooseFiles() {
        guard let window = NSApp.keyWindow else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "ipa") ?? .item]
        panel.allowsMultipleSelection = true
        panel.beginSheetModal(for: window) { response in
            if response == .OK { installer.open(panel.urls) }
        }
    }
}

@MainActor
@main

final class InstallerApp: NSObject, NSApplicationDelegate {
    private let installer = Installer()
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        installer.onAssociatedSuccess = { NSApp.terminate(nil) }
        let mainMenu = NSMenu()
        let applicationItem = NSMenuItem()
        let applicationMenu = NSMenu()
        applicationMenu.addItem(withTitle: "Quit iPhone IPA Installer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        applicationItem.submenu = applicationMenu
        mainMenu.addItem(applicationItem)
        NSApp.mainMenu = mainMenu
        showWindow()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        installer.open(urls, fromFinder: true)
        showWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showWindow()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        installer.stop()
    }

    private func showWindow() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: InstallerView(installer: installer)))
            window.title = "iPhone IPA Installer"
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        window?.makeKeyAndOrderFront(nil)
    }

    static func main() {
        let app = NSApplication.shared
        let delegate = InstallerApp()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
}
