import AppKit
import CoreServices
import Foundation

actor AppUninstallerService {
    private static let protectedBundleIDs: Set<String> = [
        "com.popmac.app",
        "com.apple.Safari", "com.apple.finder", "com.apple.AppStore",
        "com.apple.systempreferences", "com.apple.Terminal",
        "com.apple.ActivityMonitor", "com.apple.dt.Xcode",
        "com.apple.mail", "com.apple.iCal", "com.apple.AddressBook",
        "com.apple.Preview", "com.apple.TextEdit", "com.apple.calculator",
        "com.apple.MobileSMS", "com.apple.FaceTime", "com.apple.Music",
        "com.apple.TV", "com.apple.Podcasts", "com.apple.News",
        "com.apple.Maps", "com.apple.Photos", "com.apple.Notes",
        "com.apple.reminders", "com.apple.Stocks", "com.apple.Home",
        "com.apple.weather", "com.apple.clock", "com.apple.Passwords"
    ]

    func fetchInstalledApps() async -> [InstalledAppInfo] {
        await fetchInstalledAppsFast()
    }

    /// Phase 1 (~100ms): Enumerate installed apps and query Spotlight cached physical sizes
    /// without crawling hundreds of thousands of internal bundle files synchronously.
    func fetchInstalledAppsFast() async -> [InstalledAppInfo] {
        let runningIDs = await MainActor.run {
            Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        }

        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let searchRoots: [(path: String, maxDepth: Int)] = [
            ("/Applications", 2),
            ("\(home)/Applications", 2),
            ("/Users/Shared", 1)
        ]

        let fm = FileManager.default
        var seenPaths = Set<String>()
        var apps: [InstalledAppInfo] = []

        for (root, maxDepth) in searchRoots {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: root, isDirectory: &isDir), isDir.boolValue else { continue }
            guard let enumerator = fm.enumerator(
                at: URL(fileURLWithPath: root),
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) else { continue }

            while let url = enumerator.nextObject() as? URL {
                if Task.isCancelled { return apps }
                if url.pathExtension.lowercased() != "app" {
                    if enumerator.level >= maxDepth {
                        enumerator.skipDescendants()
                    }
                    continue
                }
                enumerator.skipDescendants()

                let normPath = url.standardizedFileURL.path
                if seenPaths.contains(normPath) { continue }
                if normPath.hasPrefix("/System") { continue }

                guard let vals = try? url.resourceValues(forKeys: [.isSymbolicLinkKey]),
                      vals.isSymbolicLink != true else { continue }

                guard let bundle = Bundle(url: url) else { continue }
                let bundleID = bundle.bundleIdentifier ?? url.deletingPathExtension().lastPathComponent
                if Self.protectedBundleIDs.contains(bundleID) || bundleID.hasPrefix("com.apple.") {
                    continue
                }

                let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? url.deletingPathExtension().lastPathComponent
                let version = (bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? ""
                let size = Self.fastSpotlightSize(at: url) ?? -1

                seenPaths.insert(normPath)
                apps.append(InstalledAppInfo(
                    id: normPath,
                    name: name,
                    bundleID: bundleID,
                    version: version,
                    appURL: url,
                    bundleSize: size,
                    isRunning: runningIDs.contains(bundleID)
                ))
            }
        }

        return apps.sorted { a, b in
            if a.bundleSize != b.bundleSize { return a.bundleSize > b.bundleSize }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    /// Phase 2 (background): Compute accurate allocated sizes in parallel only for apps missing Spotlight metadata.
    func computeBundleSizes(for apps: [InstalledAppInfo]) async -> [String: Int64] {
        let missing = apps.filter { $0.bundleSize < 0 }
        guard !missing.isEmpty else { return [:] }

        return await withTaskGroup(of: (String, Int64).self, returning: [String: Int64].self) { group in
            var nextIdx = 0
            let maxConcurrency = 6

            func enqueue() {
                guard nextIdx < missing.count else { return }
                let app = missing[nextIdx]
                nextIdx += 1
                group.addTask {
                    let sz = Self.directoryAllocatedSize(at: app.appURL)
                    return (app.id, sz)
                }
            }

            for _ in 0..<min(maxConcurrency, missing.count) {
                enqueue()
            }

            var result: [String: Int64] = [:]
            while let (id, sz) = await group.next() {
                result[id] = sz
                enqueue()
            }
            return result
        }
    }

    private nonisolated static func fastSpotlightSize(at url: URL) -> Int64? {
        guard let md = MDItemCreateWithURL(nil, url as CFURL) else { return nil }
        if let n = MDItemCopyAttribute(md, "kMDItemPhysicalSize" as CFString) as? NSNumber, n.int64Value > 0 {
            return n.int64Value
        }
        if let n = MDItemCopyAttribute(md, kMDItemFSSize) as? NSNumber, n.int64Value > 0 {
            return n.int64Value
        }
        return nil
    }

    func scanRelatedArtifacts(for app: InstalledAppInfo, exclusions: [String]) async -> [AppArtifactItem] {
        var artifacts: [AppArtifactItem] = []
        var seenPaths = Set<String>()

        // 1. Always include the .app bundle itself
        let appPath = app.appURL.standardizedFileURL.path
        let resolvedBundleSize = app.bundleSize >= 0 ? app.bundleSize : Self.directoryAllocatedSize(at: app.appURL)
        seenPaths.insert(appPath)
        artifacts.append(AppArtifactItem(
            id: appPath,
            url: app.appURL,
            name: app.appURL.lastPathComponent,
            path: appPath,
            size: resolvedBundleSize,
            kind: .appBundle,
            isSelected: true
        ))

        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let searchDirs: [(path: String, kind: AppArtifactKind)] = [
            ("\(home)/Library/Application Support", .applicationSupport),
            ("\(home)/Library/Caches", .caches),
            ("\(home)/Library/Preferences", .preferences),
            ("\(home)/Library/Containers", .containers),
            ("\(home)/Library/Group Containers", .containers),
            ("\(home)/Library/Logs", .logs),
            ("\(home)/Library/Saved Application State", .savedState),
            ("\(home)/Library/HTTPStorages", .caches),
            ("\(home)/Library/WebKit", .caches),
            ("\(home)/Library/LaunchAgents", .launchItems),
            ("\(home)/Library/Cookies", .other),
            ("\(home)/Library/Application Scripts", .other)
        ]

        let matcher = ArtifactMatcher(app: app)
        let fm = FileManager.default

        for (dirPath, kind) in searchDirs {
            if Task.isCancelled { break }
            guard let children = try? fm.contentsOfDirectory(atPath: dirPath) else { continue }
            for child in children {
                if child == ".DS_Store" || child == ".localized" { continue }
                let fullPath = (dirPath as NSString).appendingPathComponent(child)
                let norm = URL(fileURLWithPath: fullPath).standardizedFileURL.path
                if seenPaths.contains(norm) { continue }
                if !PathSafetyGuard.isSafeToTrash(norm, exclusions: exclusions) { continue }

                if matcher.matches(entryName: child) {
                    let url = URL(fileURLWithPath: norm)
                    if let attrs = try? fm.attributesOfItem(atPath: norm),
                       (attrs[.type] as? FileAttributeType) == .typeSymbolicLink {
                        continue
                    }
                    let size = Self.directoryAllocatedSize(at: url)
                    seenPaths.insert(norm)
                    artifacts.append(AppArtifactItem(
                        id: norm,
                        url: url,
                        name: child,
                        path: norm,
                        size: size,
                        kind: kind,
                        isSelected: true
                    ))
                }
            }
        }

        return artifacts.sorted { a, b in
            if a.kind == .appBundle && b.kind != .appBundle { return true }
            if a.kind != .appBundle && b.kind == .appBundle { return false }
            return a.size > b.size
        }
    }

    func trashArtifacts(
        app: InstalledAppInfo,
        artifacts: [AppArtifactItem],
        exclusions: [String]
    ) async -> (trashed: Int, failed: Int, freedBytes: Int64, details: [(path: String, size: Int64, ok: Bool, err: String?)]) {
        // Quit running app gracefully before moving its bundle/files to Trash
        if app.isRunning {
            await MainActor.run {
                for running in NSWorkspace.shared.runningApplications where running.bundleIdentifier == app.bundleID {
                    running.terminate()
                }
            }
            try? await Task.sleep(nanoseconds: 500_000_000)
        }

        var trashed = 0
        var failed = 0
        var freed: Int64 = 0
        var details: [(path: String, size: Int64, ok: Bool, err: String?)] = []

        for item in artifacts where item.isSelected {
            do {
                try PathSafetyGuard.safeTrash(path: item.path, exclusions: exclusions)
                trashed += 1
                freed += item.size
                details.append((item.path, item.size, true, nil))
            } catch {
                failed += 1
                details.append((item.path, 0, false, error.localizedDescription))
            }
        }
        return (trashed, failed, freed, details)
    }

    // MARK: - Precision Artifact Matcher (avoids false positives on short generic names)

    struct ArtifactMatcher {
        let lowerBundleID: String
        let normalizedBundleID: String
        let normalizedAppName: String
        let normalizedStem: String

        init(app: InstalledAppInfo) {
            self.lowerBundleID = app.bundleID.lowercased()
            self.normalizedBundleID = Self.normalize(app.bundleID)
            self.normalizedAppName = Self.normalize(app.name)
            let stem = app.appURL.deletingPathExtension().lastPathComponent
            self.normalizedStem = Self.normalize(stem)
        }

        func matches(entryName: String) -> Bool {
            let lower = entryName.lowercased()
            let base = (entryName as NSString).deletingPathExtension.lowercased()
            let normEntry = Self.normalize(base.isEmpty ? lower : base)

            // 1. Exact or prefix bundle ID match (e.g. com.foo.bar, com.foo.bar.plist, TEAMID.com.foo.bar)
            if lowerBundleID.count >= 5 {
                if lower == lowerBundleID
                    || base == lowerBundleID
                    || lower.hasPrefix(lowerBundleID + ".")
                    || lower.hasSuffix("." + lowerBundleID)
                    || lower.contains("." + lowerBundleID + ".") {
                    return true
                }
            }

            // 2. Normalized app name / .app stem exact match (only if >= 4 chars to avoid generic collisions)
            if normalizedAppName.count >= 4 && normEntry == normalizedAppName {
                return true
            }
            if normalizedStem.count >= 4 && normEntry == normalizedStem {
                return true
            }

            // 3. Reverse-DNS suffix matching the normalized app name (e.g. com.vendor.AppName)
            if normalizedAppName.count >= 5 && lower.contains(".") {
                let lastComp = Self.normalize(base.split(separator: ".").last.map(String.init) ?? "")
                if lastComp == normalizedAppName || (normalizedStem.count >= 5 && lastComp == normalizedStem) {
                    return true
                }
            }

            return false
        }

        static func normalize(_ text: String) -> String {
            text.lowercased().filter { $0.isLetter || $0.isNumber }
        }
    }

    private static func directoryAllocatedSize(at url: URL) -> Int64 {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey]
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { return 0 }
        if !isDir.boolValue {
            guard let vals = try? url.resourceValues(forKeys: keys), vals.isSymbolicLink != true else { return 0 }
            return Int64(vals.totalFileAllocatedSize ?? vals.fileAllocatedSize ?? vals.fileSize ?? 0)
        }
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: Array(keys),
            options: []
        ) else { return 0 }

        var total: Int64 = 0
        var count = 0
        while let fileURL = enumerator.nextObject() as? URL {
            count += 1
            if count > 40_000 { break }
            guard let vals = try? fileURL.resourceValues(forKeys: keys),
                  vals.isSymbolicLink != true,
                  vals.isRegularFile == true else { continue }
            total += Int64(vals.totalFileAllocatedSize ?? vals.fileAllocatedSize ?? vals.fileSize ?? 0)
        }
        return total
    }
}
