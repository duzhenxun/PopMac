import AppKit
import CryptoKit
import Foundation

// MARK: - Release Metadata & Update State

struct AppReleaseInfo: Sendable, Equatable {
    let version: String
    let tag: String
    let downloadURL: URL
    let releasePageURL: URL
    let sizeBytes: Int64
    let sha256: String?
    let publishedAt: String?
    let notarized: Bool
    var releaseNotes: String? = nil
}

struct StagedAppUpdate: Sendable, Equatable {
    let version: String
    let stagedAppPath: String
    let targetAppPath: String
    let workDirPath: String
}

enum AppUpdatePhase: Equatable, Sendable {
    case idle
    case checking
    case downloading(progress: Double, receivedBytes: Int64, totalBytes: Int64)
    case verifying
    case installing
    case readyToRestart(StagedAppUpdate)
    case relaunching
}

enum AppUpdateStageOutcome: Sendable {
    case staged(StagedAppUpdate)
    case openedInstallerDMG(dmgPath: String)
}

enum AppUpdateInstallOutcome: Sendable {
    case relaunchingApp(targetPath: String)
    case openedInstallerDMG(dmgPath: String)
}

// MARK: - Native DMG Auto-Update Service

actor AppUpdateService {
    static let officialManifestURL = URL(string: "https://popmac.app/releases/latest.json")!
    static let githubLatestAPIURL = URL(string: "https://api.github.com/repos/duzhenxun/PopMac/releases/latest")!
    static let openSourceRepoURL = URL(string: "https://github.com/duzhenxun/PopMac")!
    static let defaultReleasePageURL = URL(string: "https://popmac.app/")!

    // MARK: - Version Comparison

    nonisolated static func normalizeVersion(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("v") || trimmed.hasPrefix("V") {
            return String(trimmed.dropFirst())
        }
        return trimmed
    }

    /// Returns true if `remote` is strictly newer than `local` using semantic versioning.
    /// Pre-release suffixes (e.g. `1.0.0-beta.1`) sort lower than the corresponding stable release (`1.0.0`).
    nonisolated static func isNewerVersion(_ remote: String, than local: String) -> Bool {
        let r = parseSemver(remote)
        let l = parseSemver(local)
        let maxLen = max(r.core.count, l.core.count)
        for i in 0..<maxLen {
            let rv = i < r.core.count ? r.core[i] : 0
            let lv = i < l.core.count ? l.core[i] : 0
            if rv != lv { return rv > lv }
        }
        // Core versions equal: stable > prerelease
        if r.prerelease == nil && l.prerelease != nil { return true }
        if r.prerelease != nil && l.prerelease == nil { return false }
        if let rp = r.prerelease, let lp = l.prerelease {
            return rp.localizedStandardCompare(lp) == .orderedDescending
        }
        return false
    }

    private nonisolated static func parseSemver(_ raw: String) -> (core: [Int], prerelease: String?) {
        let cleaned = normalizeVersion(raw)
        let parts = cleaned.split(separator: "-", maxSplits: 1).map(String.init)
        let core = parts[0]
            .split(separator: ".")
            .map { Int($0.filter(\.isNumber)) ?? 0 }
        let pre = parts.count > 1 && !parts[1].isEmpty ? parts[1] : nil
        return (core, pre)
    }

    // MARK: - Manifest Parsers (official latest.json + GitHub Releases API fallback)

    nonisolated static func parseOfficialManifest(_ data: Data) -> AppReleaseInfo? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let rawVersion = (json["version"] as? String) ?? (json["tag"] as? String) ?? ""
        let version = normalizeVersion(rawVersion)
        guard !version.isEmpty else { return nil }

        let tag = (json["tag"] as? String) ?? "v\(version)"
        let rawDL = (json["downloadUrl"] as? String) ?? (json["latestDownloadUrl"] as? String) ?? ""
        guard let downloadURL = URL(string: rawDL), downloadURL.scheme?.hasPrefix("http") == true else {
            return nil
        }
        let pageURL = ((json["githubReleaseUrl"] as? String).flatMap(URL.init(string:))) ?? defaultReleasePageURL
        let sizeBytes = (json["sizeBytes"] as? NSNumber)?.int64Value ?? 0
        let sha = (json["sha256"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let publishedAt = json["publishedAt"] as? String
        let notarized = (json["notarized"] as? Bool) ?? false
        let notes = (json["releaseNotes"] as? String) ?? (json["notes"] as? String)

        return AppReleaseInfo(
            version: version,
            tag: tag,
            downloadURL: downloadURL,
            releasePageURL: pageURL,
            sizeBytes: sizeBytes,
            sha256: (sha?.count == 64) ? sha : nil,
            publishedAt: publishedAt,
            notarized: notarized,
            releaseNotes: notes
        )
    }

    nonisolated static func parseGitHubRelease(_ data: Data) -> AppReleaseInfo? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String else {
            return nil
        }
        if (json["draft"] as? Bool) == true || (json["prerelease"] as? Bool) == true {
            return nil
        }
        let version = normalizeVersion(tag)
        guard !version.isEmpty else { return nil }

        let assets = (json["assets"] as? [[String: Any]]) ?? []
        let dmgAsset = assets.first(where: {
            let name = ($0["name"] as? String)?.lowercased() ?? ""
            return name.hasSuffix(".dmg") && name.contains("universal")
        }) ?? assets.first(where: {
            (($0["name"] as? String)?.lowercased() ?? "").hasSuffix(".dmg")
        })

        guard let asset = dmgAsset,
              let dlStr = asset["browser_download_url"] as? String,
              let downloadURL = URL(string: dlStr) else {
            return nil
        }

        let sizeBytes = (asset["size"] as? NSNumber)?.int64Value ?? 0
        let pageURL = ((json["html_url"] as? String).flatMap(URL.init(string:))) ?? defaultReleasePageURL
        let publishedAt = json["published_at"] as? String
        let body = json["body"] as? String

        return AppReleaseInfo(
            version: version,
            tag: tag,
            downloadURL: downloadURL,
            releasePageURL: pageURL,
            sizeBytes: sizeBytes,
            sha256: nil,
            publishedAt: publishedAt,
            notarized: false,
            releaseNotes: body
        )
    }

    /// Formats ISO-8601 date strings (e.g. `2026-12-25T03:28:19Z`) to `YYYY-MM-DD`.
    nonisolated static func formatPublishedDate(_ raw: String?) -> String? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        if raw.count >= 10 {
            let prefix10 = String(raw.prefix(10))
            let parts = prefix10.split(separator: "-")
            if parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2 {
                return prefix10
            }
        }
        return raw
    }

    /// Extracts up to `maxItems` clean changelog bullet lines from GitHub Release Markdown notes,
    /// automatically preferring localized Chinese segments on Chinese UI and English on other UIs.
    nonisolated static func extractTopHighlights(
        from markdown: String?,
        language: AppLanguage,
        maxItems: Int = 3
    ) -> (items: [String], hasMore: Bool) {
        guard let markdown, !markdown.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return ([], false)
        }
        let isChinese = (language == .zhHans || language == .zhHant)
        let lines = markdown.components(separatedBy: .newlines)
        var bullets: [String] = []
        var stopReached = false

        for rawLine in lines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("### ") {
                let lower = trimmed.lowercased()
                if lower.contains("install") || lower.contains("安装") || lower.contains("sha-256") || lower.contains("checksum") {
                    stopReached = true
                }
                continue
            }
            if stopReached { break }

            // Only pick top-level or primary highlight bullets
            let isIndentedSubBullet = rawLine.hasPrefix("  -") || rawLine.hasPrefix("  *") || rawLine.hasPrefix("    ")
            let bulletContent: String? = {
                if trimmed.hasPrefix("- ") { return String(trimmed.dropFirst(2)) }
                if trimmed.hasPrefix("* ") { return String(trimmed.dropFirst(2)) }
                if trimmed.hasPrefix("• ") { return String(trimmed.dropFirst(2)) }
                return nil
            }()
            guard let content = bulletContent else { continue }
            if isIndentedSubBullet && !bullets.isEmpty {
                // Append concise sub-bullet detail if parent bullet only had a heading
                let cleanedSub = cleanMarkdownInline(content)
                if bullets[bullets.count - 1].count < 28 && !cleanedSub.isEmpty {
                    bullets[bullets.count - 1] += " — " + localizeBilingualSegment(cleanedSub, preferChinese: isChinese)
                }
                continue
            }

            let cleaned = cleanMarkdownInline(content).trimmingCharacters(in: CharacterSet(charactersIn: "：: "))
            guard !cleaned.isEmpty else { continue }
            bullets.append(localizeBilingualSegment(cleaned, preferChinese: isChinese))
        }

        let hasMore = bullets.count > maxItems
        return (Array(bullets.prefix(maxItems)), hasMore)
    }

    private nonisolated static func cleanMarkdownInline(_ text: String) -> String {
        text
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "`", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private nonisolated static func localizeBilingualSegment(_ text: String, preferChinese: Bool) -> String {
        // Handle bilingual "English Heading / 中文标题：中文说明" format cleanly
        if let slashRange = text.range(of: " / ") {
            let left = String(text[..<slashRange.lowerBound]).trimmingCharacters(in: .whitespaces)
            let right = String(text[slashRange.upperBound...]).trimmingCharacters(in: .whitespaces)
            let rightHasCJK = right.unicodeScalars.contains { $0.value >= 0x4E00 && $0.value <= 0x9FFF }
            if rightHasCJK {
                if preferChinese {
                    return right
                } else {
                    // Keep English heading; if right side has colon + CJK only, return clean English heading
                    if let colonIdx = right.firstIndex(where: { $0 == "：" || $0 == ":" }) {
                        let afterColon = String(right[right.index(after: colonIdx)...]).trimmingCharacters(in: .whitespaces)
                        let afterIsMostlyASCII = afterColon.unicodeScalars.filter({ $0.isASCII }).count > afterColon.count / 2
                        return afterIsMostlyASCII && !afterColon.isEmpty ? "\(left): \(afterColon)" : left
                    }
                    return left
                }
            }
        }
        return text
    }

    // MARK: - Check for Updates

    func checkForUpdate(currentVersion: String) async -> Result<AppReleaseInfo?, Error> {
        var lastError: Error? = nil

        // 1. Primary: Official popmac.app release manifest
        do {
            var req = URLRequest(url: Self.officialManifestURL)
            req.timeoutInterval = 8
            req.cachePolicy = .reloadIgnoringLocalCacheData
            req.setValue("PopMac/\(currentVersion)", forHTTPHeaderField: "User-Agent")

            let (data, resp) = try await URLSession.shared.data(for: req)
            if let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
               var info = Self.parseOfficialManifest(data) {
                guard Self.isNewerVersion(info.version, than: currentVersion) else {
                    return .success(nil)
                }
                if (info.releaseNotes ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if let notes = await fetchGitHubReleaseNotes(tag: info.tag, currentVersion: currentVersion) {
                        info.releaseNotes = notes
                    }
                }
                return .success(info)
            }
        } catch {
            lastError = error
        }

        // 2. Fallback: GitHub Releases latest API
        do {
            var req = URLRequest(url: Self.githubLatestAPIURL)
            req.timeoutInterval = 10
            req.cachePolicy = .reloadIgnoringLocalCacheData
            req.setValue("PopMac/\(currentVersion)", forHTTPHeaderField: "User-Agent")
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                throw NSError(domain: "PopMac.Update", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid HTTP response"])
            }
            if http.statusCode == 404 {
                // No published releases yet
                return .success(nil)
            }
            guard (200...299).contains(http.statusCode) else {
                throw NSError(domain: "PopMac.Update", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "HTTP \(http.statusCode)"])
            }
            if let info = Self.parseGitHubRelease(data) {
                return .success(Self.isNewerVersion(info.version, than: currentVersion) ? info : nil)
            }
            return .success(nil)
        } catch {
            return .failure(lastError ?? error)
        }
    }

    private func fetchGitHubReleaseNotes(tag: String, currentVersion: String) async -> String? {
        let encodedTag = tag.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? tag
        guard let url = URL(string: "https://api.github.com/repos/duzhenxun/PopMac/releases/tags/\(encodedTag)") else {
            return nil
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 4.5
        req.cachePolicy = .reloadIgnoringLocalCacheData
        req.setValue("PopMac/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let body = json["body"] as? String, !body.isEmpty else {
            return nil
        }
        return body
    }

    // MARK: - Download, Verify, Stage & On-Click Restart

    func downloadAndStage(
        _ release: AppReleaseInfo,
        onPhase: @escaping @Sendable (AppUpdatePhase) -> Void
    ) async -> Result<AppUpdateStageOutcome, Error> {
        let fm = FileManager.default
        let workDir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("PopMacUpdate-\(UUID().uuidString)", isDirectory: true)

        do {
            try fm.createDirectory(at: workDir, withIntermediateDirectories: true)
            let dmgFileName = release.downloadURL.lastPathComponent.hasSuffix(".dmg")
                ? release.downloadURL.lastPathComponent
                : "PopMac-\(release.version).dmg"
            let dmgURL = workDir.appendingPathComponent(dmgFileName)

            onPhase(.downloading(progress: 0, receivedBytes: 0, totalBytes: release.sizeBytes))
            try await downloadFile(from: release.downloadURL, to: dmgURL, expectedTotal: release.sizeBytes) { progress, received, total in
                onPhase(.downloading(progress: progress, receivedBytes: received, totalBytes: total))
            }

            onPhase(.verifying)
            if let expectedSHA = release.sha256 {
                guard let actualSHA = Self.computeSHA256(url: dmgURL) else {
                    throw NSError(domain: "PopMac.Update", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to compute SHA-256 of downloaded DMG"])
                }
                guard actualSHA.lowercased() == expectedSHA.lowercased() else {
                    try? fm.removeItem(at: workDir)
                    throw NSError(domain: "PopMac.Update", code: 422, userInfo: [NSLocalizedDescriptionKey: "SHA-256 verification failed"])
                }
            }

            onPhase(.installing)
            let mountPoint = try await attachDMG(at: dmgURL.path)
            defer {
                Task.detached(priority: .utility) {
                    _ = Self.runSync("/usr/bin/hdiutil", ["detach", mountPoint, "-force"])
                }
            }

            let mountedAppURL = URL(fileURLWithPath: mountPoint).appendingPathComponent("PopMac.app")
            let execPath = mountedAppURL.appendingPathComponent("Contents/MacOS/PopMac").path
            guard fm.fileExists(atPath: execPath),
                  Bundle(url: mountedAppURL)?.bundleIdentifier == "com.popmac.app" else {
                throw NSError(domain: "PopMac.Update", code: 500, userInfo: [NSLocalizedDescriptionKey: "Downloaded DMG does not contain a valid PopMac.app"])
            }

            let stagedAppURL = workDir.appendingPathComponent("PopMac.app")
            if fm.fileExists(atPath: stagedAppURL.path) {
                try fm.removeItem(at: stagedAppURL)
            }
            try fm.copyItem(at: mountedAppURL, to: stagedAppURL)
            _ = Self.runSync("/usr/bin/hdiutil", ["detach", mountPoint, "-force"])
            _ = Self.runSync("/usr/bin/xattr", ["-cr", stagedAppURL.path])

            let targetAppPath = resolveInstallTargetPath()
            let targetParent = URL(fileURLWithPath: targetAppPath).deletingLastPathComponent().path

            guard fm.isWritableFile(atPath: targetParent) else {
                await MainActor.run {
                    _ = NSWorkspace.shared.open(dmgURL)
                }
                return .success(.openedInstallerDMG(dmgPath: dmgURL.path))
            }

            let staged = StagedAppUpdate(
                version: release.version,
                stagedAppPath: stagedAppURL.path,
                targetAppPath: targetAppPath,
                workDirPath: workDir.path
            )
            onPhase(.readyToRestart(staged))
            return .success(.staged(staged))
        } catch {
            return .failure(error)
        }
    }

    func relaunchIntoStagedUpdate(_ staged: StagedAppUpdate) throws {
        guard FileManager.default.fileExists(atPath: staged.stagedAppPath) else {
            throw NSError(domain: "PopMac.Update", code: 404, userInfo: [NSLocalizedDescriptionKey: "Staged update bundle no longer exists"])
        }
        try launchAtomicSwapAndRelaunch(
            stagedAppPath: staged.stagedAppPath,
            targetAppPath: staged.targetAppPath,
            workDirPath: staged.workDirPath
        )
    }

    func downloadAndInstall(
        _ release: AppReleaseInfo,
        onPhase: @escaping @Sendable (AppUpdatePhase) -> Void
    ) async -> Result<AppUpdateInstallOutcome, Error> {
        let fm = FileManager.default
        let workDir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("PopMacUpdate-\(UUID().uuidString)", isDirectory: true)

        do {
            try fm.createDirectory(at: workDir, withIntermediateDirectories: true)
            let dmgFileName = release.downloadURL.lastPathComponent.hasSuffix(".dmg")
                ? release.downloadURL.lastPathComponent
                : "PopMac-\(release.version).dmg"
            let dmgURL = workDir.appendingPathComponent(dmgFileName)

            onPhase(.downloading(progress: 0, receivedBytes: 0, totalBytes: release.sizeBytes))
            try await downloadFile(from: release.downloadURL, to: dmgURL, expectedTotal: release.sizeBytes) { progress, received, total in
                onPhase(.downloading(progress: progress, receivedBytes: received, totalBytes: total))
            }

            // Verify SHA-256 checksum if provided in latest.json
            onPhase(.verifying)
            if let expectedSHA = release.sha256 {
                guard let actualSHA = Self.computeSHA256(url: dmgURL) else {
                    throw NSError(domain: "PopMac.Update", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to compute SHA-256 of downloaded DMG"])
                }
                guard actualSHA.lowercased() == expectedSHA.lowercased() else {
                    try? fm.removeItem(at: workDir)
                    throw NSError(domain: "PopMac.Update", code: 422, userInfo: [NSLocalizedDescriptionKey: "SHA-256 verification failed"])
                }
            }

            // Mount DMG, extract PopMac.app, detach DMG
            onPhase(.installing)
            let mountPoint = try await attachDMG(at: dmgURL.path)
            defer {
                Task.detached(priority: .utility) {
                    _ = Self.runSync("/usr/bin/hdiutil", ["detach", mountPoint, "-force"])
                }
            }

            let mountedAppURL = URL(fileURLWithPath: mountPoint).appendingPathComponent("PopMac.app")
            let execPath = mountedAppURL.appendingPathComponent("Contents/MacOS/PopMac").path
            guard fm.fileExists(atPath: execPath),
                  Bundle(url: mountedAppURL)?.bundleIdentifier == "com.popmac.app" else {
                throw NSError(domain: "PopMac.Update", code: 500, userInfo: [NSLocalizedDescriptionKey: "Downloaded DMG does not contain a valid PopMac.app"])
            }

            let stagedAppURL = workDir.appendingPathComponent("PopMac.app")
            if fm.fileExists(atPath: stagedAppURL.path) {
                try fm.removeItem(at: stagedAppURL)
            }
            try fm.copyItem(at: mountedAppURL, to: stagedAppURL)
            _ = Self.runSync("/usr/bin/hdiutil", ["detach", mountPoint, "-force"])
            _ = Self.runSync("/usr/bin/xattr", ["-cr", stagedAppURL.path])

            // Determine safe writable target .app path
            let targetAppPath = resolveInstallTargetPath()
            let targetParent = URL(fileURLWithPath: targetAppPath).deletingLastPathComponent().path

            guard fm.isWritableFile(atPath: targetParent) else {
                // Non-admin user without write permission to /Applications: fall back to opening DMG
                await MainActor.run {
                    _ = NSWorkspace.shared.open(dmgURL)
                }
                return .success(.openedInstallerDMG(dmgPath: dmgURL.path))
            }

            onPhase(.relaunching)
            try launchAtomicSwapAndRelaunch(
                stagedAppPath: stagedAppURL.path,
                targetAppPath: targetAppPath,
                workDirPath: workDir.path
            )
            return .success(.relaunchingApp(targetPath: targetAppPath))
        } catch {
            return .failure(error)
        }
    }

    private func resolveInstallTargetPath() -> String {
        let current = Bundle.main.bundlePath
        if current.hasSuffix(".app") {
            let parent = URL(fileURLWithPath: current).deletingLastPathComponent().path
            if FileManager.default.isWritableFile(atPath: parent) {
                return current
            }
        }
        return "/Applications/PopMac.app"
    }

    private func launchAtomicSwapAndRelaunch(
        stagedAppPath: String,
        targetAppPath: String,
        workDirPath: String
    ) throws {
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let backupPath = "\(targetAppPath).popmac-backup-\(currentPID)"
        let qStaged = Self.shellQuote(stagedAppPath)
        let qTarget = Self.shellQuote(targetAppPath)
        let qBackup = Self.shellQuote(backupPath)
        let qWork = Self.shellQuote(workDirPath)

        // Wait up to 10s for current PopMac process to quit, swap .app atomically, clear xattr, and relaunch
        let script = """
        PID=\(currentPID)
        for _ in $(seq 1 50); do
          if ! kill -0 "$PID" 2>/dev/null; then break; fi
          sleep 0.2
        done
        if [ -e \(qTarget) ]; then
          /bin/mv \(qTarget) \(qBackup) || exit 1
        fi
        if /bin/mv \(qStaged) \(qTarget); then
          /bin/rm -rf \(qBackup) \(qWork)
          /usr/bin/xattr -cr \(qTarget) 2>/dev/null || true
          /usr/bin/open -n \(qTarget)
        else
          if [ -e \(qBackup) ]; then
            /bin/mv \(qBackup) \(qTarget)
          fi
          /bin/rm -rf \(qWork)
          exit 1
        fi
        """

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/sh")
        proc.arguments = ["-c", script]
        proc.standardInput = FileHandle.nullDevice
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        try proc.run()
    }

    private func attachDMG(at dmgPath: String) async throws -> String {
        try await withCheckedThrowingContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                let res = Self.runSync("/usr/bin/hdiutil", ["attach", dmgPath, "-nobrowse", "-readonly", "-plist"])
                guard res.status == 0,
                      let data = res.output.data(using: .utf8),
                      let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
                      let entities = plist["system-entities"] as? [[String: Any]],
                      let mountPoint = entities.compactMap({ $0["mount-point"] as? String }).first(where: { !$0.isEmpty }) else {
                    cont.resume(throwing: NSError(
                        domain: "PopMac.Update",
                        code: Int(res.status),
                        userInfo: [NSLocalizedDescriptionKey: "Failed to mount update DMG"]
                    ))
                    return
                }
                cont.resume(returning: mountPoint)
            }
        }
    }

    private func downloadFile(
        from url: URL,
        to destinationURL: URL,
        expectedTotal: Int64,
        onProgress: @escaping @Sendable (Double, Int64, Int64) -> Void
    ) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            let delegate = DownloadProgressDelegate(
                destinationURL: destinationURL,
                expectedTotal: expectedTotal,
                onProgress: onProgress,
                completion: { result in
                    cont.resume(with: result)
                }
            )
            let config = URLSessionConfiguration.ephemeral
            config.timeoutIntervalForRequest = 30
            config.timeoutIntervalForResource = 600
            let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
            var req = URLRequest(url: url)
            req.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")
            let task = session.downloadTask(with: req)
            delegate.attach(session: session)
            task.resume()
        }
    }

    private nonisolated static func computeSHA256(url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            guard let chunk = try? handle.read(upToCount: 256 * 1024), !chunk.isEmpty else { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private nonisolated static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private nonisolated static func runSync(_ path: String, _ args: [String]) -> (status: Int32, output: String) {
        let p = Process()
        let out = Pipe()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        p.standardOutput = out
        p.standardError = Pipe()
        do {
            try p.run()
            let data = out.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            return (p.terminationStatus, String(data: data, encoding: .utf8) ?? "")
        } catch {
            return (-1, error.localizedDescription)
        }
    }
}

// MARK: - Streaming Download Delegate

private final class DownloadProgressDelegate: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let destinationURL: URL
    private let expectedTotal: Int64
    private let onProgress: @Sendable (Double, Int64, Int64) -> Void
    private let lock = NSLock()
    private var completion: ((Result<Void, Error>) -> Void)?
    private var session: URLSession?

    init(
        destinationURL: URL,
        expectedTotal: Int64,
        onProgress: @escaping @Sendable (Double, Int64, Int64) -> Void,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        self.destinationURL = destinationURL
        self.expectedTotal = expectedTotal
        self.onProgress = onProgress
        self.completion = completion
    }

    func attach(session: URLSession) {
        lock.lock()
        self.session = session
        lock.unlock()
    }

    private func finish(_ result: Result<Void, Error>) {
        lock.lock()
        let cb = completion
        completion = nil
        let sess = session
        session = nil
        lock.unlock()
        sess?.finishTasksAndInvalidate()
        cb?(result)
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        let total = totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : expectedTotal
        let progress = total > 0 ? min(1.0, max(0.0, Double(totalBytesWritten) / Double(total))) : 0
        onProgress(progress, totalBytesWritten, total)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        if let http = downloadTask.response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            finish(.failure(NSError(
                domain: "PopMac.Update",
                code: http.statusCode,
                userInfo: [NSLocalizedDescriptionKey: "Download failed (HTTP \(http.statusCode))"]
            )))
            return
        }
        do {
            let fm = FileManager.default
            if fm.fileExists(atPath: destinationURL.path) {
                try fm.removeItem(at: destinationURL)
            }
            try fm.moveItem(at: location, to: destinationURL)
            finish(.success(()))
        } catch {
            finish(.failure(error))
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            finish(.failure(error))
        }
    }
}
