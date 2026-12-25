import Darwin
import Foundation
import SwiftUI

@_silgen_name("removefile_state_alloc")
private func popmac_removefile_state_alloc() -> OpaquePointer?

@_silgen_name("removefile_state_free")
private func popmac_removefile_state_free(_ state: OpaquePointer?) -> Int32

@_silgen_name("removefile")
private func popmac_removefile(_ path: UnsafePointer<CChar>, _ state: OpaquePointer?, _ flags: UInt32) -> Int32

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
        group: JunkGroup? = nil,
        exclusions: [String],
        onProgress: (@Sendable (JunkScanProgress) -> Void)? = nil
    ) async -> [JunkCategory] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let hasFDA = PermissionService.hasFullDiskAccess()
        let allSpecs = Self.buildSpecs(home: home, hasFDA: hasFDA)
        let specs = group.map { targetGroup in allSpecs.filter { $0.group == targetGroup } } ?? allSpecs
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
                hasFDA: hasFDA,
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
        struct CleanWorkItem: Sendable {
            let path: String
            let size: Int64
            let isTrashBin: Bool
        }
        struct CleanOutcome: Sendable {
            let path: String
            let size: Int64
            let succeeded: Bool
            let error: String?
        }

        let trashPrefix = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".Trash").standardizedFileURL.path + "/"

        var workItems: [CleanWorkItem] = []
        for category in categories where !category.items.isEmpty {
            let isTrashBin = category.id == "trash_bin"
            for item in category.items where item.isSelected {
                workItems.append(CleanWorkItem(path: item.path, size: item.size, isTrashBin: isTrashBin))
            }
        }
        guard !workItems.isEmpty else {
            return JunkCleanSummary(cleanedCount: 0, failedCount: 0, bytesFreed: 0, details: [])
        }

        // Execute deletions concurrently (up to 8 workers) using Darwin native removefile() for Trash
        // so emptying huge 10GB+ Trash bins with hundreds of nested directories finishes in seconds.
        let maxConcurrency = min(8, workItems.count)
        var outcomes: [CleanOutcome] = []
        outcomes.reserveCapacity(workItems.count)

        await withTaskGroup(of: CleanOutcome.self) { group in
            var nextIdx = 0

            func enqueue(_ item: CleanWorkItem) {
                group.addTask {
                    if item.isTrashBin {
                        let norm = URL(fileURLWithPath: item.path).standardizedFileURL.path
                        guard norm.hasPrefix(trashPrefix) else {
                            return CleanOutcome(path: item.path, size: 0, succeeded: false, error: "Not a Trash child item")
                        }
                        if let err = Self.fastRemoveTrashPath(norm) {
                            return CleanOutcome(path: item.path, size: 0, succeeded: false, error: err)
                        }
                        return CleanOutcome(path: item.path, size: item.size, succeeded: true, error: nil)
                    } else {
                        do {
                            try PathSafetyGuard.safeTrash(path: item.path, exclusions: exclusions)
                            return CleanOutcome(path: item.path, size: item.size, succeeded: true, error: nil)
                        } catch {
                            return CleanOutcome(path: item.path, size: 0, succeeded: false, error: error.localizedDescription)
                        }
                    }
                }
            }

            while nextIdx < maxConcurrency {
                enqueue(workItems[nextIdx])
                nextIdx += 1
            }

            for await outcome in group {
                outcomes.append(outcome)
                if nextIdx < workItems.count && !Task.isCancelled {
                    enqueue(workItems[nextIdx])
                    nextIdx += 1
                }
            }
        }

        var cleaned = 0
        var failed = 0
        var freed: Int64 = 0
        var details: [(path: String, size: Int64, succeeded: Bool, error: String?)] = []
        details.reserveCapacity(outcomes.count)

        for o in outcomes {
            if o.succeeded {
                cleaned += 1
                freed += o.size
            } else {
                failed += 1
            }
            details.append((o.path, o.size, o.succeeded, o.error))
        }

        return JunkCleanSummary(cleanedCount: cleaned, failedCount: failed, bytesFreed: freed, details: details)
    }

    /// Ultra-fast native macOS recursive deletion for verified `~/.Trash/*` items via Darwin `removefile(3)`.
    /// Clears immutable flags if needed and falls back to `FileManager.removeItem` on error.
    private nonisolated static func fastRemoveTrashPath(_ normPath: String) -> String? {
        let state = popmac_removefile_state_alloc()
        defer { _ = popmac_removefile_state_free(state) }

        let recursiveFlag: UInt32 = 1 // REMOVEFILE_RECURSIVE (1 << 0)
        let rc = normPath.withCString { cPath -> Int32 in
            let res = popmac_removefile(cPath, state, recursiveFlag)
            if res == 0 { return 0 }
            // Retry once after clearing user immutable flag (e.g. locked files inside Trash)
            _ = chflags(cPath, 0)
            return popmac_removefile(cPath, state, recursiveFlag)
        }
        if rc == 0 { return nil }

        // Final fallback via FileManager to get a descriptive NSError if still blocked
        do {
            try FileManager.default.removeItem(atPath: normPath)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    // MARK: - Specs (combining PureMac developer caches & Lemon-style Chinese app caches)

    /// Discovers strictly rebuildable cache, log, and cloud-media folders across major IM / chat apps
    /// (DingTalk, Telegram, WeChat Temp, WeCom, Lark/Feishu, WhatsApp) while NEVER touching chat databases.
    private nonisolated static func discoverIMSafeCachePaths(home: String, hasFDA: Bool) -> [String] {
        let fm = FileManager.default
        var paths: [String] = []
        var seen = Set<String>()

        func addIfExists(_ path: String) {
            if fm.fileExists(atPath: path), seen.insert(path).inserted {
                paths.append(path)
            }
        }

        // 1. DingTalk (modern sandboxed + legacy)
        var dingTalkRoots = ["\(home)/Library/Application Support/DingTalkMac"]
        if hasFDA {
            dingTalkRoots.insert("\(home)/Library/Containers/com.alibaba.DingTalkMac/Data/Library/Application Support/DingTalkMac", at: 0)
            dingTalkRoots.insert("\(home)/Library/Containers/5ZSL2CJU2T.com.dingtalk.mac/Data/Library/Application Support/DingTalkMac", at: 0)
            addIfExists("\(home)/Library/Containers/5ZSL2CJU2T.com.dingtalk.mac/Data/tmp")
            addIfExists("\(home)/Library/Containers/5ZSL2CJU2T.com.dingtalk.mac/Data/Library/WebKit")
            addIfExists("\(home)/Library/Containers/com.alibaba.DingTalkMac/Data/tmp")
        }
        let dingTopSafe = ["log", "holmeslogs", "image_translate_cache"]
        let dingAcctSafe = ["resource_cache", "EAppFiles", "ImageFiles", "VideoFiles", "theme_cache", "BILogStorage"]
        for root in dingTalkRoots {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: root, isDirectory: &isDir), isDir.boolValue else { continue }
            for name in dingTopSafe { addIfExists("\(root)/\(name)") }
            if let children = try? fm.contentsOfDirectory(atPath: root) {
                for child in children where child.contains("_v") {
                    let acctDir = "\(root)/\(child)"
                    var acctIsDir: ObjCBool = false
                    guard fm.fileExists(atPath: acctDir, isDirectory: &acctIsDir), acctIsDir.boolValue else { continue }
                    for sub in dingAcctSafe { addIfExists("\(acctDir)/\(sub)") }
                }
            }
        }

        if hasFDA {
            // 2. Telegram macOS (App Store & Direct builds): cloud-synced media cache + logs
            let tgRoot = "\(home)/Library/Group Containers/6N38VWS5BX.ru.keepcoder.Telegram"
            for channel in ["appstore", "stable", "beta"] {
                let base = "\(tgRoot)/\(channel)"
                addIfExists("\(base)/logs")
                if let entries = try? fm.contentsOfDirectory(atPath: base) {
                    for entry in entries where entry.hasPrefix("account-") {
                        addIfExists("\(base)/\(entry)/postbox/media")
                        addIfExists("\(base)/\(entry)/postbox/temp")
                    }
                }
            }

            // 3. WeChat / WeCom temp & logs (never touches Message/*.db)
            let wechatAppSup = "\(home)/Library/Containers/com.tencent.xinWeChat/Data/Library/Application Support/com.tencent.xinWeChat"
            if let vers = try? fm.contentsOfDirectory(atPath: wechatAppSup) {
                for v in vers where !v.hasPrefix(".") {
                    let vDir = "\(wechatAppSup)/\(v)"
                    if let accts = try? fm.contentsOfDirectory(atPath: vDir) {
                        for acct in accts where acct.count >= 16 {
                            addIfExists("\(vDir)/\(acct)/Temp")
                            addIfExists("\(vDir)/\(acct)/Message/MessageTemp")
                        }
                    }
                }
            }
            addIfExists("\(home)/Library/Containers/com.tencent.WeWorkMac/Data/Library/Application Support/WXWork/Temp")
            addIfExists("\(home)/Library/Containers/com.tencent.WeWorkMac/Data/Library/Application Support/WXWork/Log")
        }

        // 4. Lark / Feishu & WhatsApp caches/logs
        for larkName in ["LarkShell", "Feishu", "Lark"] {
            let larkDir = "\(home)/Library/Application Support/\(larkName)"
            for sub in ["Cache", "Code Cache", "GPUCache", "logs", "Logs", "Crashpad"] {
                addIfExists("\(larkDir)/\(sub)")
            }
        }
        if hasFDA {
            addIfExists("\(home)/Library/Group Containers/group.net.whatsapp.WhatsApp.shared/Logs")
            addIfExists("\(home)/Library/Group Containers/group.net.whatsapp.WhatsApp.shared/Library/Caches")
        }

        return paths
    }

    /// Discovers browser profile web caches (`Code Cache`, `Service Worker/CacheStorage`, `GPUCache`)
    /// inside Chrome / Edge / Arc / Brave Application Support profiles (never touches Cookies / Login Data / Bookmarks).
    private nonisolated static func discoverBrowserProfileCaches(home: String) -> [String] {
        let fm = FileManager.default
        var paths: [String] = []
        let browserRoots = [
            "\(home)/Library/Application Support/Google/Chrome",
            "\(home)/Library/Application Support/Microsoft Edge",
            "\(home)/Library/Application Support/Arc/User Data",
            "\(home)/Library/Application Support/BraveSoftware/Brave-Browser"
        ]
        for root in browserRoots {
            guard let entries = try? fm.contentsOfDirectory(atPath: root) else { continue }
            for entry in entries where entry == "Default" || entry.hasPrefix("Profile ") {
                let p = "\(root)/\(entry)"
                for sub in ["Code Cache", "GPUCache", "Service Worker/CacheStorage", "ShaderCache", "GrShaderCache"] {
                    let full = "\(p)/\(sub)"
                    var isDir: ObjCBool = false
                    if fm.fileExists(atPath: full, isDirectory: &isDir), isDir.boolValue {
                        paths.append(full)
                    }
                }
            }
        }
        return paths
    }

    /// Discovers creative & video editor rebuildable caches (JianyingPro / CapCut Cache, CEF, Log — never Projects;
    /// Adobe Media Cache / Common Caches; OBS / Insta360 logs).
    private nonisolated static func discoverCreativeMediaCaches(home: String, hasFDA: Bool) -> [String] {
        let fm = FileManager.default
        var paths: [String] = []
        var seen = Set<String>()

        func addIfDir(_ path: String) {
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue, seen.insert(path).inserted {
                paths.append(path)
            }
        }

        // JianyingPro & CapCut (direct + App Store container when FDA is granted) — strictly skips `Projects` user drafts!
        var jyRoots = [
            "\(home)/Movies/JianyingPro/User Data",
            "\(home)/Movies/CapCut/User Data"
        ]
        if hasFDA {
            jyRoots.append("\(home)/Library/Containers/com.lemon.lvpro/Data/Movies/JianyingPro/User Data")
            jyRoots.append("\(home)/Library/Containers/com.lemon.lvoverseas/Data/Movies/CapCut/User Data")
        }
        for root in jyRoots {
            for sub in ["Cache", "CEF", "Log", "Logs", "Temp"] {
                addIfDir("\(root)/\(sub)")
            }
        }

        // Adobe Photoshop / Premiere / After Effects rebuildable media caches
        addIfDir("\(home)/Library/Caches/Adobe")
        addIfDir("\(home)/Library/Application Support/Adobe/Common/Media Cache")
        addIfDir("\(home)/Library/Application Support/Adobe/Common/Media Cache Files")
        addIfDir("\(home)/Library/Application Support/Adobe/Common/Peak Files")
        addIfDir("\(home)/Library/Application Support/Adobe/Common/Team Projects Cache")

        // OBS Studio / Insta360 Studio logs & caches
        addIfDir("\(home)/Library/Application Support/obs-studio/logs")
        addIfDir("\(home)/Library/Application Support/obs-studio/crashes")
        addIfDir("\(home)/Library/Application Support/Insta360/Insta360 Studio/log")
        addIfDir("\(home)/Library/Application Support/Insta360/Insta360 Studio/cache")

        return paths
    }

    /// Discovers strictly rebuildable pure-cache subfolders up to depth 3 across ALL installed third-party
    /// desktop apps & IDEs (`~/Library/Application Support/<App>/...`, JetBrains, Electron Partitions,
    /// `Service Worker/CacheStorage`, updater download caches, sandbox `Containers/*/Data/Library/Caches`,
    /// and third-party `Group Containers`). Never touches Apple system containers, databases, cookies, or configs.
    private nonisolated static func discoverThirdPartyAppCachePaths(home: String, hasFDA: Bool) -> [String] {
        let fm = FileManager.default
        var paths: [String] = []
        var seen = Set<String>()

        func addIfDirExists(_ path: String) {
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue, seen.insert(path).inserted {
                paths.append(path)
            }
        }

        // 1. Standalone ~/Library/Application Support/Caches + JetBrains IDE caches/logs
        let appSupportRoot = "\(home)/Library/Application Support"
        addIfDirExists("\(appSupportRoot)/Caches")
        addIfDirExists("\(home)/Library/Caches/JetBrains")
        addIfDirExists("\(home)/Library/Logs/JetBrains")

        // 2. Universal depth 1..3 pure cache scan across ALL third-party apps & IDEs in ~/Library/Application Support/
        let pureCacheLeafNames: Set<String> = [
            "cache", "caches", "code cache", "gpucache", "cacheddata",
            "cachedextensionvsixs", "cachedprofilesdata",
            "dawnwebgpucache", "dawngraphitecache", "shadercache", "grshadercache",
            "graphitedawncache", "webcache", "cachestorage", "crashpad", "logs", "log"
        ]
        // Sub-containers that hold Electron/WebView/profile sub-caches (safe to descend into, never deleted directly)
        let descendableSubdirs: Set<String> = [
            "partitions", "service worker", "default", "webstorage", "profiles"
        ]
        let excludedAppSupportDirs: Set<String> = [
            "apple", "clouddocs", "addressbook", "mobilesync", "dock", "knowledge",
            "fileprovider", "callhistorydb", "syncservices", "icloud", "caches",
            "google", "microsoft edge", "arc", "bravesoftware", "firefox",
            "dingtalkmac", "larkshell", "feishu", "lark",
            "popmac", "com.popmac.app"
        ]

        func scanAppDir(_ dirPath: String, depth: Int, isUpdaterDir: Bool) {
            guard depth <= 3, let children = try? fm.contentsOfDirectory(atPath: dirPath) else { return }
            for child in children where !child.hasPrefix(".") {
                let lower = child.lowercased()
                let full = "\(dirPath)/\(child)"
                var isDir: ObjCBool = false
                guard fm.fileExists(atPath: full, isDirectory: &isDir), isDir.boolValue else { continue }

                if pureCacheLeafNames.contains(lower) || (isUpdaterDir && (lower == "download" || lower == "downloads" || lower == "updates")) {
                    addIfDirExists(full)
                    continue
                }

                // Descend into Partitions/*, Service Worker/, Profile folders, or hex profile folders (e.g. WeChat DevTools)
                let looksLikeProfileHash = (depth == 1 && child.count >= 24 && child.allSatisfy { $0.isHexDigit })
                if depth < 3 && (descendableSubdirs.contains(lower) || lower.hasPrefix("profile") || depth == 2 && dirPath.lowercased().hasSuffix("/partitions") || looksLikeProfileHash) {
                    scanAppDir(full, depth: depth + 1, isUpdaterDir: isUpdaterDir)
                }
            }
        }

        if let appDirs = try? fm.contentsOfDirectory(atPath: appSupportRoot) {
            for appDir in appDirs {
                let lower = appDir.lowercased()
                if appDir.hasPrefix(".") || lower.hasPrefix("com.apple.") || excludedAppSupportDirs.contains(lower) {
                    continue
                }
                let fullAppDir = "\(appSupportRoot)/\(appDir)"
                var isDir: ObjCBool = false
                guard fm.fileExists(atPath: fullAppDir, isDirectory: &isDir), isDir.boolValue else { continue }
                let isUpdater = lower.contains("updater") || lower.contains("shipit")
                scanAppDir(fullAppDir, depth: 1, isUpdaterDir: isUpdater)
            }
        }

        // 3. Third-party sandboxed app caches, tmp, WebKit & Logs in ~/Library/Containers/<id>/Data/... (requires FDA to avoid per-container macOS 15 TCC popups)
        if hasFDA {
            let containersRoot = "\(home)/Library/Containers"
            let excludedContainers: Set<String> = [
                "com.tencent.xinwechat",
                "com.tencent.weworkmac",
                "com.tencent.qq",
                "5zsl2cju2t.com.dingtalk.mac",
                "com.alibaba.dingtalkmac",
                "com.popmac.app"
            ]
            if let containers = try? fm.contentsOfDirectory(atPath: containersRoot) {
                for container in containers {
                    let lower = container.lowercased()
                    if container.hasPrefix(".") || lower.hasPrefix("com.apple.") || excludedContainers.contains(lower) {
                        continue
                    }
                    let dataRoot = "\(containersRoot)/\(container)/Data"
                    addIfDirExists("\(dataRoot)/Library/Caches")
                    addIfDirExists("\(dataRoot)/tmp")
                    addIfDirExists("\(dataRoot)/Library/WebKit")
                    addIfDirExists("\(dataRoot)/Library/Logs")
                }
            }

            // WPS Office sandbox caches/logs (never touches user documents)
            let wpsKingsoft = "\(home)/Library/Containers/com.kingsoft.wpsoffice.mac/Data/.kingsoft/office6"
            addIfDirExists("\(wpsKingsoft)/logs")
            addIfDirExists("\(wpsKingsoft)/cache")
            addIfDirExists("\(wpsKingsoft)/res/cache")
        }

        // 4. Third-party ~/Library/WebKit/* and ~/Library/HTTPStorages/* (excluding Apple system bundles)
        for libBucket in ["WebKit", "HTTPStorages"] {
            let bucketRoot = "\(home)/Library/\(libBucket)"
            if let entries = try? fm.contentsOfDirectory(atPath: bucketRoot) {
                for entry in entries {
                    let lower = entry.lowercased()
                    if entry.hasPrefix(".") || lower.hasPrefix("com.apple.") || lower.hasPrefix("apple.") || lower.contains("popmac") {
                        continue
                    }
                    addIfDirExists("\(bucketRoot)/\(entry)")
                }
            }
        }

        // 5. Third-party Group Containers Caches / Logs (requires FDA to avoid macOS group-container TCC popups)
        if hasFDA {
            let groupRoot = "\(home)/Library/Group Containers"
            if let groups = try? fm.contentsOfDirectory(atPath: groupRoot) {
                for grp in groups {
                    let lower = grp.lowercased()
                    if grp.hasPrefix(".") || lower.contains("com.apple.") || lower.hasPrefix("apple.")
                        || lower.contains("telegram") || lower.contains("whatsapp") {
                        continue
                    }
                    addIfDirExists("\(groupRoot)/\(grp)/Library/Caches")
                    addIfDirExists("\(groupRoot)/\(grp)/Logs")
                }
            }
        }

        return paths
    }

    /// Discovers safe rebuildable tool/runtime caches under `~/.cache/*`, while STRICTLY skipping
    /// downloaded AI model weight directories (HuggingFace, Whisper, PyTorch, ModelScope, Ollama, MLX, etc.)
    /// so users never accidentally delete multi-GB models that take hours to re-download.
    private nonisolated static func discoverSafeDotCachePaths(home: String) -> [String] {
        let fm = FileManager.default
        let dotCache = "\(home)/.cache"
        guard let entries = try? fm.contentsOfDirectory(atPath: dotCache) else { return [] }
        let protectedModelDirs: Set<String> = [
            "huggingface", "whisper", "torch", "modelscope", "ollama",
            "lm-studio", "mlx", "clip", "diffusers", "transformers",
            "sentence_transformers", "fastembed", "tiktoken", "nltk_data",
            "keras", "tensorflow", "onnx", "vllm", "llama.cpp", "gpt4all",
            "comfyui", "stable-diffusion",
            // Claimed by dedicated brew_node_caches / dev_lang_caches categories to avoid double-counting
            "pip", "pypoetry", "yarn", "pnpm", "deno"
        ]
        var paths: [String] = []
        for entry in entries where !entry.hasPrefix(".") {
            let lower = entry.lowercased()
            if protectedModelDirs.contains(lower) || lower.contains("huggingface") || lower.contains("whisper") || lower.contains("model") {
                continue
            }
            paths.append("\(dotCache)/\(entry)")
        }
        return paths
    }

    private nonisolated static func buildSpecs(home: String, hasFDA: Bool) -> [CategorySpec] {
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
                defaultSelected: true,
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
                id: "mail_attachments",
                title: "Mail Downloads & Attachments",
                subtitle: "Cached email attachment previews from Apple Mail (re-downloadable from mail server)",
                group: .system,
                icon: "envelope.open.fill",
                iconColor: PulseTheme.blue,
                iconBg: PulseTheme.blueTint,
                safety: .caution,
                requiresFDA: true,
                defaultSelected: true,
                childScanRoots: [
                    "\(home)/Library/Mail Downloads",
                    "\(home)/Library/Containers/com.apple.mail/Data/Library/Mail Downloads"
                ],
                directPaths: [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "ios_backups",
                title: "iOS Backups & Firmware Caches",
                subtitle: "Local iPhone/iPad backups, iOS software update packages & iPod Photo Cache",
                group: .system,
                icon: "iphone.gen3",
                iconColor: PulseTheme.amber,
                iconBg: PulseTheme.amberTint,
                safety: .userData,
                requiresFDA: true,
                defaultSelected: false,
                childScanRoots: [
                    "\(home)/Library/Application Support/MobileSync/Backup",
                    "\(home)/Library/iTunes/iPhone Software Updates",
                    "\(home)/Library/iTunes/iPad Software Updates"
                ],
                directPaths: hasFDA ? [
                    "\(home)/Pictures/iPod Photo Cache"
                ] : [],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "browser_caches",
                title: "Browser Caches",
                subtitle: "Safari, Chrome, Edge, Arc, Brave, Firefox, Opera & QQ Browser web caches",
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
                    "\(home)/Library/Caches/com.apple.Safari",
                    "\(home)/Library/Caches/Firefox",
                    "\(home)/Library/Caches/Opera",
                    "\(home)/Library/Caches/com.operasoftware.Opera",
                    "\(home)/Library/Caches/QQBrowser2"
                ],
                directPaths: Self.discoverBrowserProfileCaches(home: home),
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "desktop_app_caches",
                title: "Third-Party App Caches",
                subtitle: "Rebuildable Cache / Code Cache / GPUCache / Logs across installed desktop & sandboxed apps",
                group: .software,
                icon: "square.grid.2x2.fill",
                iconColor: PulseTheme.blue,
                iconBg: PulseTheme.blueTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [],
                directPaths: Self.discoverThirdPartyAppCachePaths(home: home, hasFDA: hasFDA),
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "creative_media_caches",
                title: "Video & Creative Caches",
                subtitle: "JianyingPro / CapCut render caches, Adobe Media Cache & OBS logs (never touches Projects)",
                group: .software,
                icon: "film.stack.fill",
                iconColor: PulseTheme.purple,
                iconBg: PulseTheme.purpleTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [],
                directPaths: Self.discoverCreativeMediaCaches(home: home, hasFDA: hasFDA),
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "wechat_im_caches",
                title: "WeChat / IM Caches",
                subtitle: "WeChat, WeCom, DingTalk, Telegram, Lark & QQ cache folders",
                group: .software,
                icon: "message.fill",
                iconColor: PulseTheme.primary,
                iconBg: PulseTheme.primaryTint,
                safety: .caution,
                requiresFDA: true,
                defaultSelected: true,
                childScanRoots: (hasFDA ? [
                    "\(home)/Library/Containers/com.tencent.xinWeChat/Data/Library/Caches",
                    "\(home)/Library/Containers/com.tencent.WeWorkMac/Data/Library/Caches",
                    "\(home)/Library/Containers/com.tencent.qq/Data/Library/Caches",
                    "\(home)/Library/Containers/5ZSL2CJU2T.com.dingtalk.mac/Data/Library/Caches",
                    "\(home)/Library/Containers/com.alibaba.DingTalkMac/Data/Library/Caches"
                ] : []) + [
                    "\(home)/Library/Caches/com.alibaba.DingTalkMac",
                    "\(home)/Library/Caches/com.electron.lark"
                ],
                directPaths: Self.discoverIMSafeCachePaths(home: home, hasFDA: hasFDA),
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "xcode_junk",
                title: "Xcode Build Junk",
                subtitle: "DerivedData, Archives, Simulators, Previews, SwiftPM & DeviceSupport",
                group: .software,
                icon: "hammer.fill",
                iconColor: PulseTheme.blue,
                iconBg: PulseTheme.blueTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [
                    "\(home)/Library/Developer/Xcode/DerivedData",
                    "\(home)/Library/Developer/Xcode/Archives",
                    "\(home)/Library/Developer/CoreSimulator/Caches",
                    "\(home)/Library/Developer/Xcode/iOS DeviceSupport",
                    "\(home)/Library/Developer/Xcode/watchOS DeviceSupport",
                    "\(home)/Library/Developer/Xcode/tvOS DeviceSupport",
                    "\(home)/Library/Developer/Xcode/macOS DeviceSupport",
                    "\(home)/Library/Developer/Xcode/iOS Device Logs",
                    "\(home)/Library/Developer/XCTestDevices",
                    "\(home)/Library/Developer/Xcode/UserData/Previews"
                ],
                directPaths: [
                    "\(home)/Library/Caches/com.apple.dt.Xcode",
                    "\(home)/Library/Caches/org.swift.swiftpm"
                ],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "brew_node_caches",
                title: "Brew & Node Caches",
                subtitle: "Homebrew, npm, pnpm, yarn, bun & deno global package caches",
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
                    "\(home)/Library/Caches/npm",
                    "\(home)/Library/Caches/Yarn",
                    "\(home)/.cache/yarn",
                    "\(home)/.bun/install/cache",
                    "\(home)/Library/Caches/deno"
                ],
                directPaths: [
                    "\(home)/Library/pnpm/store",
                    "\(home)/.local/share/pnpm/store",
                    "\(home)/.pnpm-store",
                    "\(home)/.cache/pnpm"
                ],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "dev_lang_caches",
                title: "Go / Cargo / Python",
                subtitle: "pip, uv, Poetry, CocoaPods, Go build, Gradle, Cargo, Dart/Flutter, Maven & NuGet",
                group: .software,
                icon: "terminal.fill",
                iconColor: PulseTheme.purple,
                iconBg: PulseTheme.purpleTint,
                safety: .safe,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [
                    "\(home)/Library/Caches/pip",
                    "\(home)/Library/Caches/uv",
                    "\(home)/Library/Caches/pypoetry",
                    "\(home)/Library/Caches/go-build",
                    "\(home)/Library/Caches/CocoaPods",
                    "\(home)/.gradle/caches",
                    "\(home)/.gradle/wrapper/dists",
                    "\(home)/.cargo/registry/cache",
                    "\(home)/.cargo/registry/index",
                    "\(home)/.cargo/git/db",
                    "\(home)/.cargo/git/checkouts",
                    "\(home)/.pub-cache/hosted",
                    "\(home)/.pub-cache/git",
                    "\(home)/.local/share/NuGet/http-cache"
                ],
                directPaths: [
                    "\(home)/.cache/pip",
                    "\(home)/.cache/pypoetry",
                    "\(home)/.m2/repository",
                    "\(home)/.nuget/packages"
                ],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            ),
            CategorySpec(
                id: "ai_tool_caches",
                title: "AI & Runtime Caches",
                subtitle: "Playwright, Puppeteer, Electron, Docker/OrbStack logs & ~/.cache tools (protects AI models)",
                group: .software,
                icon: "cpu.fill",
                iconColor: PulseTheme.coral,
                iconBg: PulseTheme.coralTint,
                safety: .caution,
                requiresFDA: false,
                defaultSelected: true,
                childScanRoots: [
                    "\(home)/Library/Caches/ms-playwright",
                    "\(home)/Library/Caches/electron",
                    "\(home)/Library/Caches/electron-builder",
                    "\(home)/Library/Caches/node-gyp"
                ],
                directPaths: Self.discoverSafeDotCachePaths(home: home) + (hasFDA ? [
                    "\(home)/Library/Containers/com.docker.docker/Data/cache",
                    "\(home)/Library/Containers/com.docker.docker/Data/log",
                    "\(home)/Library/Containers/com.docker.docker/Data/tmp",
                    "\(home)/Library/Group Containers/group.com.docker/Caches"
                ] : []) + [
                    "\(home)/.docker/cli-plugins/.cache",
                    "\(home)/.docker/buildx/cache",
                    "\(home)/.orbstack/log",
                    "\(home)/Library/Caches/dev.kdrag0n.MacVirt",
                    "\(home)/Library/Logs/OrbStack",
                    "\(home)/.ollama/logs",
                    "\(home)/Library/Caches/com.electron.ollama",
                    "\(home)/.lmstudio/server-logs"
                ],
                fileExtensionsFilter: nil,
                minAgeDays: nil
            )
        ]
    }

    nonisolated static func serializeCategories(_ categories: [JunkCategory]) -> [PersistedJunkCategoryRecord] {
        categories.map { cat in
            PersistedJunkCategoryRecord(
                id: cat.id,
                isSelected: cat.isSelected,
                items: cat.items,
                accessDenied: cat.accessDenied
            )
        }
    }

    nonisolated static func restoreCategories(_ records: [PersistedJunkCategoryRecord]) -> [JunkCategory] {
        guard !records.isEmpty else { return [] }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let hasFDA = PermissionService.hasFullDiskAccess()
        let specsByID = Dictionary(
            uniqueKeysWithValues: buildSpecs(home: home, hasFDA: hasFDA).map { ($0.id, $0) }
        )
        var restored: [JunkCategory] = []
        restored.reserveCapacity(records.count)

        for rec in records {
            guard let spec = specsByID[rec.id] else { continue }
            let liveItems = rec.items.filter { Darwin.access($0.path, F_OK) == 0 }
            let total = liveItems.reduce(0) { $0 + $1.size }
            let hasSelected = rec.isSelected && liveItems.contains(where: \.isSelected)
            restored.append(JunkCategory(
                id: spec.id,
                title: spec.title,
                subtitle: spec.subtitle,
                group: spec.group,
                icon: spec.icon,
                iconColor: spec.iconColor,
                iconBg: spec.iconBg,
                safety: spec.safety,
                requiresFDA: spec.requiresFDA,
                isSelected: hasSelected,
                items: liveItems,
                totalSize: total,
                accessDenied: rec.accessDenied && liveItems.isEmpty
            ))
        }
        return restored
    }

    // MARK: - Scanner

    private func scanCategory(
        spec: CategorySpec,
        hasFDA: Bool,
        exclusions: [String],
        onSubPath: ((String, Double, Int64, Int) -> Void)? = nil
    ) -> JunkCategory {
        // Without Full Disk Access, skip probing TCC-gated Trash / Mail / iOS Backup roots so macOS never bombards with popups
        if !hasFDA && spec.requiresFDA && spec.id != "wechat_im_caches" {
            return JunkCategory(
                id: spec.id,
                title: spec.title,
                subtitle: spec.subtitle,
                group: spec.group,
                icon: spec.icon,
                iconColor: spec.iconColor,
                iconBg: spec.iconBg,
                safety: spec.safety,
                requiresFDA: true,
                isSelected: false,
                items: [],
                totalSize: 0,
                accessDenied: true
            )
        }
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
        let minDirectSize: Int64 = spec.id == "desktop_app_caches" ? 512 * 1024 : 1
        for (dIdx, direct) in spec.directPaths.enumerated() {
            if Task.isCancelled { break }
            if seenPaths.contains(direct) { continue }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: direct, isDirectory: &isDir) else { continue }
            if !PathSafetyGuard.isSafeToTrash(direct, exclusions: exclusions) { continue }
            let subFrac = (Double(spec.childScanRoots.count) + Double(dIdx) / Double(directTotal)) / Double(rootCount)
            onSubPath?(direct, subFrac, 0, 0)
            let size = allocatedSize(atPath: direct, isDirectory: isDir.boolValue)
            if size >= minDirectSize {
                seenPaths.insert(direct)
                items.append(JunkItem(
                    id: direct,
                    path: direct,
                    name: Self.friendlyDirectCacheName(for: direct),
                    size: size,
                    isDirectory: isDir.boolValue
                ))
                onSubPath?(direct, subFrac, size, 1)
            }
        }

        items.sort { $0.size > $1.size }
        let total = items.reduce(0) { $0 + $1.size }
        let defaultSelected = spec.defaultSelected && total > 0 && !accessDenied
        for i in items.indices {
            items[i].isSelected = defaultSelected
        }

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
            isSelected: defaultSelected,
            items: items,
            totalSize: total,
            accessDenied: (accessDenied || (!hasFDA && spec.requiresFDA)) && items.isEmpty
        )
    }

    private nonisolated static func friendlyDirectCacheName(for path: String) -> String {
        let comps = (path as NSString).pathComponents
        let last = comps.last ?? path
        let lowerPath = path.lowercased()
        if lowerPath.contains("keepcoder.telegram") {
            if last.lowercased() == "media" { return "Telegram · Media Cache" }
            if last.lowercased() == "logs" { return "Telegram · Logs" }
            return "Telegram · \(last)"
        }
        if lowerPath.contains("/jianyingpro/") {
            return "剪映专业版 · \(last)"
        }
        if lowerPath.contains("/capcut/") {
            return "CapCut · \(last)"
        }
        if lowerPath.contains("/adobe/") {
            return "Adobe · \(last)"
        }
        if lowerPath.contains("/library/webkit/") && comps.count >= 2 {
            return "\(last) · WebKit"
        }
        if lowerPath.contains("/library/httpstorages/") && comps.count >= 2 {
            return "\(last) · HTTP Cache"
        }
        let genericNames: Set<String> = [
            "cache", "caches", "code cache", "gpucache", "cacheddata",
            "cachedextensionvsixs", "cachedprofilesdata", "cachestorage",
            "dawnwebgpucache", "dawngraphitecache", "shadercache", "grshadercache",
            "graphitedawncache", "webcache", "crashpad", "logs", "log",
            "download", "downloads", "updates", "temp", "tmp", "webkit", "media", "cef"
        ]
        guard genericNames.contains(last.lowercased()) else { return last }
        if let idx = comps.firstIndex(of: "Containers"), idx + 1 < comps.count {
            return "\(comps[idx + 1]) · \(last)"
        }
        if let idx = comps.firstIndex(of: "Group Containers"), idx + 1 < comps.count {
            return "\(comps[idx + 1]) · \(last)"
        }
        if let idx = comps.firstIndex(of: "Application Support"), idx + 1 < comps.count {
            let parent = comps[idx + 1]
            if parent.caseInsensitiveCompare(last) != .orderedSame {
                return "\(parent) · \(last)"
            }
            return "Application Support · \(last)"
        }
        return last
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
