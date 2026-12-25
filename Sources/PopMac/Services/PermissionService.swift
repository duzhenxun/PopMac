import AppKit
import Darwin
import Foundation

enum PermissionService {
    /// Checks whether the process truly has Full Disk Access by probing the system TCC database
    /// with POSIX `open` + 1-byte `read` (never triggers a consent popup, and immediately returns
    /// `false` on `EPERM`/`EACCES` so empty user directories never cause false positives).
    static func hasFullDiskAccess() -> Bool {
        let systemTCC = "/Library/Application Support/com.apple.TCC/TCC.db"
        let fd = Darwin.open(systemTCC, O_RDONLY)
        if fd >= 0 {
            var byte: UInt8 = 0
            let n = Darwin.read(fd, &byte, 1)
            Darwin.close(fd)
            if n >= 0 {
                return true
            }
        } else {
            let err = Darwin.errno
            if err == EPERM || err == EACCES {
                return false
            }
        }

        // Fallback only if system TCC.db returned ENOENT (e.g. non-standard volume layout)
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let fallbackFiles = [
            "\(home)/Library/Application Support/com.apple.TCC/TCC.db",
            "\(home)/Library/Safari/CloudTabs.db",
            "\(home)/Library/Safari/Bookmarks.plist"
        ]
        for path in fallbackFiles {
            let f = Darwin.open(path, O_RDONLY)
            if f >= 0 {
                var byte: UInt8 = 0
                let n = Darwin.read(f, &byte, 1)
                Darwin.close(f)
                if n >= 0 {
                    return true
                }
            } else {
                let err = Darwin.errno
                if err == EPERM || err == EACCES {
                    return false
                }
            }
        }
        return false
    }

    static func openFullDiskAccessSettings() {
        let urls = [
            "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles",
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_AllFiles"
        ]
        for raw in urls {
            if let url = URL(string: raw), NSWorkspace.shared.open(url) {
                return
            }
        }
    }

    static func openLoginItemsSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    static func openFirewallSettings() {
        let urls = [
            "x-apple.systempreferences:com.apple.preference.security?Firewall",
            "x-apple.systempreferences:com.apple.Network-Settings.extension",
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension"
        ]
        for raw in urls {
            if let url = URL(string: raw), NSWorkspace.shared.open(url) {
                return
            }
        }
    }

    static func currentAppBundlePath() -> String {
        let bundlePath = Bundle.main.bundlePath
        if bundlePath.hasSuffix(".app") {
            return bundlePath
        }
        return "/Applications/PopMac.app"
    }

    static func currentAppBundleURL() -> URL {
        URL(fileURLWithPath: currentAppBundlePath())
    }

    static func relaunchCurrentApp() {
        let appURL = currentAppBundleURL()
        guard FileManager.default.fileExists(atPath: appURL.path) else { return }
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/sh")
        proc.arguments = ["-c", "sleep 0.6 && open -n \"\(appURL.path)\""]
        try? proc.run()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            NSApp.terminate(nil)
        }
    }

    static func copyCurrentAppToApplications() -> Result<String, Error> {
        let src = Bundle.main.bundlePath
        guard src.hasSuffix(".app") else {
            return .failure(NSError(
                domain: "PopMac.Install",
                code: 400,
                userInfo: [NSLocalizedDescriptionKey: "Run from PopMac.app bundle to copy into /Applications."]
            ))
        }
        let dest = "/Applications/PopMac.app"
        let fm = FileManager.default
        if URL(fileURLWithPath: src).standardizedFileURL == URL(fileURLWithPath: dest).standardizedFileURL {
            return .success(dest)
        }
        do {
            if fm.fileExists(atPath: dest) {
                try fm.removeItem(atPath: dest)
            }
            try fm.copyItem(atPath: src, toPath: dest)
            return .success(dest)
        } catch {
            return .failure(error)
        }
    }

    static func revealInFinder(_ path: String) {
        let url = URL(fileURLWithPath: path)
        if FileManager.default.fileExists(atPath: path) {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } else {
            let parent = url.deletingLastPathComponent()
            if FileManager.default.fileExists(atPath: parent.path) {
                NSWorkspace.shared.open(parent)
            }
        }
    }
}

enum PathSafetyGuard {
    static let protectedSystemPrefixes: [String] = [
        "/System",
        "/usr",
        "/bin",
        "/sbin",
        "/private/var/db",
        "/Library/Apple"
    ]

    /// Strict guardrail preventing accidental removal of system roots or user root folders.
    static func isSafeToTrash(_ rawPath: String, exclusions: [String] = []) -> Bool {
        let url = URL(fileURLWithPath: rawPath).standardizedFileURL
        let path = url.path
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path

        if path.isEmpty || path == "/" || path == home { return false }

        let forbiddenExact: Set<String> = [
            "/Applications",
            "/Library",
            "/Users",
            "\(home)/Desktop",
            "\(home)/Documents",
            "\(home)/Downloads",
            "\(home)/Pictures",
            "\(home)/Movies",
            "\(home)/Music",
            "\(home)/Library",
            "\(home)/Library/Caches",
            "\(home)/Library/Logs",
            "\(home)/Library/Application Support",
            "\(home)/Library/Containers",
            "\(home)/.Trash"
        ]
        if forbiddenExact.contains(path) { return false }

        // Hard denylist for iCloud / FileProvider sync databases & critical macOS system caches
        // (inspired by PureMac ProviderPaths & Tencent Lemon system filters — never safe to delete)
        let resolvedPath = url.resolvingSymlinksInPath().standardizedFileURL.path
        let protectedUserSubtrees: [String] = [
            "\(home)/Library/Mobile Documents",
            "\(home)/Library/CloudStorage",
            "\(home)/Library/Application Support/FileProvider",
            "\(home)/Library/Application Support/CloudDocs",
            "\(home)/Library/Daemon Containers",
            "\(home)/Library/Caches/CloudKit",
            "\(home)/Library/Caches/com.apple.bird",
            "\(home)/Library/Caches/com.apple.cloudkit",
            "\(home)/Library/Caches/com.apple.cloudd",
            "\(home)/Library/Caches/com.apple.FileProvider",
            "\(home)/Library/Caches/Metadata",
            "\(home)/Library/Caches/com.apple.dock",
            "\(home)/Library/Caches/com.apple.dock.iconcache",
            "\(home)/Library/Caches/com.apple.FontRegistry",
            "\(home)/Library/Caches/com.apple.IconServices",
            "\(home)/Library/Caches/com.apple.Spotlight",
            "\(home)/Library/Caches/com.apple.Safari.SafeBrowsing"
        ]
        for candidate in [path, resolvedPath] {
            if candidate.contains("com~apple~") { return false }
            for blocked in protectedUserSubtrees {
                if candidate == blocked || candidate.hasPrefix(blocked + "/") {
                    return false
                }
            }
        }

        for prefix in protectedSystemPrefixes {
            if path == prefix || path.hasPrefix(prefix + "/") {
                return false
            }
        }

        for excluded in exclusions {
            let norm = URL(fileURLWithPath: excluded).standardizedFileURL.path
            if !norm.isEmpty && (path == norm || path.hasPrefix(norm + "/")) {
                return false
            }
        }

        return true
    }

    static func isProtectedProcess(pid: Int32, name: String, path: String) -> Bool {
        if pid <= 1 || pid == ProcessInfo.processInfo.processIdentifier { return true }
        let lower = name.lowercased()
        let protectedNames: Set<String> = [
            "kernel_task", "launchd", "windowserver", "loginwindow", "finder",
            "dock", "systemuiserver", "coreaudiod", "mds", "mds_stores",
            "opendirectoryd", "distnoted", "cfprefsd", "securityd", "trustd"
        ]
        if protectedNames.contains(lower) { return true }
        if path.hasPrefix("/System/Library/CoreServices/") && lower != "safari" {
            return true
        }
        return false
    }

    @discardableResult
    static func safeTrash(path: String, exclusions: [String] = []) throws -> URL? {
        guard isSafeToTrash(path, exclusions: exclusions) else {
            throw NSError(
                domain: "PopMac.Safety",
                code: 403,
                userInfo: [NSLocalizedDescriptionKey: "Protected path cannot be deleted: \(path)"]
            )
        }
        let url = URL(fileURLWithPath: path)
        var resulting: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &resulting)
        return resulting as URL?
    }
}
