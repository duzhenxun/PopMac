import Foundation
import SwiftUI

struct JunkCleanSummary: Sendable {
    let cleanedCount: Int
    let failedCount: Int
    let bytesFreed: Int64
    let details: [(path: String, size: Int64, succeeded: Bool, error: String?)]
}

struct JunkScanProgress: Sendable {
    let completedCategories: Int
    let totalCategories: Int
    let currentCategoryID: String
    let currentCategoryTitle: String
    let currentPath: String
    let foundBytes: Int64
    let foundItems: Int
    let fraction: Double
}

actor JunkCleanerService {
    private struct CategorySpec {
        let id: String
        let title: String
        let subtitle: String
        let group: JunkGroup
        let icon: String
        let iconColor: Color
        let iconBg: Color
        let safety: SafetyTag
        let requiresFDA: Bool
        let defaultSelected: Bool
        let childScanRoots: [String]
        let directPaths: [String]
        let fileExtensionsFilter: Set<String>?
        let minAgeDays: Int?
    }

    func scanAll(
        exclusions: [String],
        onProgress: (@Sendable (JunkScanProgress) -> Void)? = nil
    ) async -> [JunkCategory] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let specs = buildSpecs(home: home)
        let totalSpecs = max(1, specs.count)
        var results: [JunkCategory] = []
        var runningBytes: Int64 = 0
        var runningItems: Int = 0
        var lastEmit = Date.distantPast

        for (catIndex, spec) in specs.enumerated() {
            if Task.isCancelled { break }
            let localizedCatTitle = L10n.t("cat.\(spec.id)")
            let initialPath = spec.childScanRoots.first ?? spec.directPaths.first ?? ""
            onProgress?(JunkScanProgress(
                completedCategories: catIndex,
                totalCategories: totalSpecs,
                currentCategoryID: spec.id,
                currentCategoryTitle: localizedCatTitle,
                currentPath: Self.displayShortPath(initialPath, home: home),
                foundBytes: runningBytes,
                foundItems: runningItems,
                fraction: Double(catIndex) / Double(totalSpecs)
            ))

            let category = scanCategory(
                spec: spec,
                exclusions: exclusions,
                onSubPath: { subPath, subFraction, deltaBytes, deltaItems in
                    runningBytes += deltaBytes
                    runningItems += deltaItems
                    let now = Date()
                    if now.timeIntervalSince(lastEmit) >= 0.05 {
                        lastEmit = now
                        let overall = (Double(catIndex) + min(0.98, max(0.0, subFraction))) / Double(totalSpecs)
                        onProgress?(JunkScanProgress(
                            completedCategories: catIndex,
                            totalCategories: totalSpecs,
                            currentCategoryID: spec.id,
                            currentCategoryTitle: localizedCatTitle,
                            currentPath: Self.displayShortPath(subPath, home: home),
                            foundBytes: runningBytes,
                            foundItems: runningItems,
                            fraction: min(0.99, overall)
                        ))
                    }
                }
            )
            results.append(category)
            await Task.yield()
        }

        onProgress?(JunkScanProgress(
            completedCategories: totalSpecs,
            totalCategories: totalSpecs,
            currentCategoryID: "",
            currentCategoryTitle: "",
            currentPath: "",
            foundBytes: runningBytes,
            foundItems: runningItems,
            fraction: 1.0
        ))
        return results
    }

    private nonisolated static func displayShortPath(_ path: String, home: String) -> String {
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }

    func clean(categories: [JunkCategory], exclusions: [String]) async -> JunkCleanSummary {
        var cleaned = 0
        var failed = 0
        var freed: Int64 = 0
        var details: [(path: String, size: Int64, succeeded: Bool, error: String?)] = []

        for category in categories where category.isSelected && !category.items.isEmpty {
            let isTrashBin = category.id == "trash_bin"
            for item in category.items {
                if Task.isCancelled { break }
                do {
                    if isTrashBin {
                        // Trash bin contents cannot be moved to Trash again; remove item inside ~/.Trash safely
                        let trashPrefix = FileManager.default.homeDirectoryForCurrentUser
                            .appendingPathComponent(".Trash").standardizedFileURL.path + "/"
                        let norm = URL(fileURLWithPath: item.path).standardizedFileURL.path
                        guard norm.hasPrefix(trashPrefix) else {
                            throw NSError(domain: "PopMac.Trash", code: 403, userInfo: [NSLocalizedDescriptionKey: "Not a Trash child item"])
                        }
                        try FileManager.default.removeItem(atPath: norm)
                    } else {
                        try PathSafetyGuard.safeTrash(path: item.path, exclusions: exclusions)
                    }
                    cleaned += 1
                    freed += item.size
                    details.append((item.path, item.size, true, nil))
                } catch {
                    failed += 1
                    details.append((item.path, 0, false, error.localizedDescription))
                }
            }
        }

        return JunkCleanSummary(cleanedCount: cleaned, failedCount: failed, bytesFreed: freed, details: details)
    }

    // MARK: - Specs (combining PureMac developer caches & Lemon-style Chinese app caches)

    private func buildSpecs(home: String) -> [CategorySpec] {
        [
            CategorySpec(
                id: "user_caches",
                title: "User App Caches",
                subtitle: "Rebuildable app caches in ~/Library/Caches",
                group: .system,
                icon: "paintbrush.fill",
                iconColor: PulseTheme.blue,
                iconBg: PulseTheme.blueTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: ["\(home)/Library/Caches"],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "system_logs",
                title: "App & System Logs",
                subtitle: "Logs and diagnostic reports in ~/Library/Logs",
                group: .system,
                icon: "doc.text.fill",
                iconColor: PulseTheme.amber,
                iconBg: PulseTheme.amberTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [
                    "\(home)/Library/Logs",
                    "\(home)/Library/Logs/DiagnosticReports"
                ],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "saved_state",
                title: "Saved Window States",
                subtitle: "Rebuildable saved window state snapshots",
                group: .system,
                icon: "macwindow.on.rectangle",
                iconColor: PulseTheme.purple,
                iconBg: PulseTheme.purpleTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: ["\(home)/Library/Saved Application State"],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "trash_bin",
                title: "Trash Bin",
                subtitle: "Deleted items currently waiting inside Trash",
                group: .system,
                icon: "trash.fill",
                iconColor: PulseTheme.coral,
                iconBg: PulseTheme.coralTint,
                safety: .userData,
                requiresFDA: true,
                defaultSelected: false,
                childScanRoots: ["\(home)/.Trash"],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "dmg_installers",
                title: "Downloaded Installers",
                subtitle: "Leftover .dmg / .pkg / .iso installers in Downloads",
                group: .system,
                icon: "shippingbox.fill",
                iconColor: PulseTheme.teal,
                iconBg: PulseTheme.tealTint,
                safety: .caution,
                requiresFDA: false,
                defaultSelected: false,
                childScanRoots: ["\(home)/Downloads"],
                directPaths: [],
                fileExtensionsFilter: ["dmg", "pkg", "iso"],
                minAgeDays: nil
            ),
            CategorySpec(
                id: "browser_caches",
                title: "Browser Caches",
                subtitle: "Chrome / Edge / Arc / Brave / Safari web caches",
                group: .software,
                icon: "globe",
                iconColor: PulseTheme.teal,
                iconBg: PulseTheme.tealTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [
                    "\(home)/Library/Caches/Google/Chrome",
                    "\(home)/Library/Caches/Microsoft Edge",
                    "\(home)/Library/Caches/company.thebrowser.Browser",
                    "\(home)/Library/Caches/BraveSoftware",
                    "\(home)/Library/Caches/com.apple.Safari"
                ],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "wechat_im_caches",
                title: "WeChat / IM Caches",
                subtitle: "WeChat, WeCom, DingTalk & Lark cache folders",
                group: .software,
                icon: "message.fill",
                iconColor: PulseTheme.primary,
                iconBg: PulseTheme.primaryTint,
                safety: .caution,
                requiresFDA: true,
                defaultSelected: false,
                childScanRoots: [
                    "\(home)/Library/Containers/com.tencent.xinWeChat/Data/Library/Caches",
                    "\(home)/Library/Containers/com.tencent.WeWorkMac/Data/Library/Caches",
                    "\(home)/Library/Caches/com.alibaba.DingTalkMac",
                    "\(home)/Library/Caches/com.electron.lark"
                ],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "xcode_junk",
                title: "Xcode Build Junk",
                subtitle: "DerivedData, Simulator caches & iOS DeviceSupport",
                group: .software,
                icon: "hammer.fill",
                iconColor: PulseTheme.blue,
                iconBg: PulseTheme.blueTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [
                    "\(home)/Library/Developer/Xcode/DerivedData",
                    "\(home)/Library/Developer/CoreSimulator/Caches",
                    "\(home)/Library/Developer/Xcode/iOS DeviceSupport"
                ],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "brew_node_caches",
                title: "Brew & Node Caches",
                subtitle: "Homebrew, npm, pnpm, yarn & bun download caches",
                group: .software,
                icon: "cube.box.fill",
                iconColor: PulseTheme.amber,
                iconBg: PulseTheme.amberTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [
                    "\(home)/Library/Caches/Homebrew",
                    "\(home)/.npm/_cacache",
                    "\(home)/Library/Caches/Yarn",
                    "\(home)/.bun/install/cache"
                ],
                directPaths: [
                    "\(home)/Library/pnpm/store"
                ],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "dev_lang_caches",
                title: "Go / Cargo / Python",
                subtitle: "pip, uv, CocoaPods, Go build, Gradle & Cargo caches",
                group: .software,
                icon: "terminal.fill",
                iconColor: PulseTheme.purple,
                iconBg: PulseTheme.purpleTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: false,
                childScanRoots: [
                    "\(home)/Library/Caches/pip",
                    "\(home)/Library/Caches/uv",
                    "\(home)/Library/Caches/go-build",
                    "\(home)/Library/Caches/CocoaPods",
                    "\(home)/.gradle/caches",
                    "\(home)/.cargo/registry/cache"
                ],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "ai_tool_caches",
                title: "AI & Runtime Caches",
                subtitle: "Playwright, Electron & node-gyp runtime caches",
                group: .software,
                icon: "cpu.fill",
                iconColor: PulseTheme.coral,
                iconBg: PulseTheme.coralTint,
                safety: .caution,
                requiresFDA: false,
                defaultSelected: false,
                childScanRoots: [
                    "\(home)/Library/Caches/ms-playwright",
                    "\(home)/Library/Caches/electron",
                    "\(home)/Library/Caches/node-gyp"
                ],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            )
        ]
    }

    // MARK: - Scanner

    private func scanCategory(
        spec: CategorySpec,
        exclusions: [String],
        onSubPath: ((String, Double, Int64, Int) -> Void)? = nil
    ) -> JunkCategory {
        let fm = FileManager.default
        var items: [JunkItem] = []
        var accessDenied = false
        var seenPaths = Set<String>()

        // Avoid double-counting browser/dev caches already covered by dedicated cards when scanning ~/Library/Caches
        let excludedChildNamesForUserCaches: Set<String> = [
            "Google", "Microsoft Edge", "company.thebrowser.Browser", "BraveSoftware",
            "com.apple.Safari", "Homebrew", "Yarn", "pip", "uv", "go-build", "CocoaPods",
            "ms-playwright", "electron", "node-gyp", "com.alibaba.DingTalkMac", "com.electron.lark",
            "CloudKit", "com.apple.helpd", "com.apple.bird"
        ]

        let rootCount = max(1, spec.childScanRoots.count + (spec.directPaths.isEmpty ? 0 : 1))
        for (rootIdx, root) in spec.childScanRoots.enumerated() {
            if Task.isCancelled { break }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: root, isDirectory: &isDir), isDir.boolValue else { continue }
            do {
                let children = try fm.contentsOfDirectory(atPath: root)
                let childTotal = max(1, children.count)
                for (cIdx, name) in children.enumerated() {
                    if Task.isCancelled { break }
                    if name == ".DS_Store" || name == ".localized" { continue }
                    if spec.id == "user_caches" && excludedChildNamesForUserCaches.contains(name) {
                        continue
                    }
                    let fullPath = (root as NSString).appendingPathComponent(name)
                    if seenPaths.contains(fullPath) { continue }
                    if spec.id != "trash_bin" && !PathSafetyGuard.isSafeToTrash(fullPath, exclusions: exclusions) {
                        continue
                    }
                    if let extFilter = spec.fileExtensionsFilter {
                        let ext = (name as NSString).pathExtension.lowercased()
                        if !extFilter.contains(ext) { continue }
                    }
                    var childIsDir: ObjCBool = false
                    guard fm.fileExists(atPath: fullPath, isDirectory: &childIsDir) else { continue }
                    // Skip symbolic links
                    if let attrs = try? fm.attributesOfItem(atPath: fullPath),
                       (attrs[.type] as? FileAttributeType) == .typeSymbolicLink {
                        continue
                    }
                    let subFrac = (Double(rootIdx) + Double(cIdx) / Double(childTotal)) / Double(rootCount)
                    onSubPath?(fullPath, subFrac, 0, 0)

                    let size = allocatedSize(atPath: fullPath, isDirectory: childIsDir.boolValue)
                    if size <= 0 { continue }
                    seenPaths.insert(fullPath)
                    items.append(JunkItem(
                        id: fullPath,
                        path: fullPath,
                        name: name,
                        size: size,
                        isDirectory: childIsDir.boolValue
                    ))
                    onSubPath?(fullPath, subFrac, size, 1)
                }
            } catch {
                accessDenied = true
            }
        }

        let directTotal = max(1, spec.directPaths.count)
        for (dIdx, direct) in spec.directPaths.enumerated() {
            if Task.isCancelled { break }
            if seenPaths.contains(direct) { continue }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: direct, isDirectory: &isDir) else { continue }
            if !PathSafetyGuard.isSafeToTrash(direct, exclusions: exclusions) { continue }
            let subFrac = (Double(spec.childScanRoots.count) + Double(dIdx) / Double(directTotal)) / Double(rootCount)
            onSubPath?(direct, subFrac, 0, 0)
            let size = allocatedSize(atPath: direct, isDirectory: isDir.boolValue)
            if size > 0 {
                seenPaths.insert(direct)
                items.append(JunkItem(
                    id: direct,
                    path: direct,
                    name: URL(fileURLWithPath: direct).lastPathComponent,
                    size: size,
                    isDirectory: isDir.boolValue
                ))
                onSubPath?(direct, subFrac, size, 1)
            }
        }

        items.sort { $0.size > $1.size }
        let total = items.reduce(0) { $0 + $1.size }

        return JunkCategory(
            id: spec.id,
            title: spec.title,
            subtitle: spec.subtitle,
            group: spec.group,
            icon: spec.icon,
            iconColor: spec.iconColor,
            iconBg: spec.iconBg,
            safety: spec.safety,
            requiresFDA: spec.requiresFDA,
            isSelected: spec.defaultSelected && total > 0 && !accessDenied,
            items: items,
            totalSize: total,
            accessDenied: accessDenied && items.isEmpty
        )
    }

    private func allocatedSize(atPath path: String, isDirectory: Bool) -> Int64 {
        let url = URL(fileURLWithPath: path)
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .fileSizeKey]

        if !isDirectory {
            guard let vals = try? url.resourceValues(forKeys: keys),
                  vals.isSymbolicLink != true else { return 0 }
            return Int64(vals.totalFileAllocatedSize ?? vals.fileAllocatedSize ?? vals.fileSize ?? 0)
        }

        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsPackageDescendants]
        ) else {
            return 0
        }

        var total: Int64 = 0
        var count = 0
        for case let fileURL as URL in enumerator {
            count += 1
            if count > 40_000 { break } // Keep scan responsive on huge cache trees
            guard let vals = try? fileURL.resourceValues(forKeys: keys),
                  vals.isSymbolicLink != true,
                  vals.isRegularFile == true else { continue }
            total += Int64(vals.totalFileAllocatedSize ?? vals.fileAllocatedSize ?? vals.fileSize ?? 0)
        }
        return total
    }
}
