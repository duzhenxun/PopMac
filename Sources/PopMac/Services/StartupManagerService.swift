import AppKit
import Foundation
import Security

actor StartupManagerService {
    private struct InstalledAppEntry {
        let bundleID: String      // lowercased
        let displayName: String   // localized display name without .app
        let bundleBaseName: String // lowercased filename without .app
        let appPath: String
    }

    func scanStartupItems() async -> [StartupItem] {
        let runningLabels = await fetchRunningLaunchLabels()
        let appIndex = Self.buildInstalledAppIndex()
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let dirs: [(String, StartupDomain)] = [
            ("\(home)/Library/LaunchAgents", .userAgent),
            ("/Library/LaunchAgents", .systemAgent),
            ("/Library/LaunchDaemons", .systemDaemon)
        ]

        var items: [StartupItem] = []
        let fm = FileManager.default

        for (dirPath, domain) in dirs {
            guard let files = try? fm.contentsOfDirectory(atPath: dirPath) else { continue }
            for file in files where file.hasSuffix(".plist") || file.hasSuffix(".plist.disabled") {
                let fullPath = (dirPath as NSString).appendingPathComponent(file)
                let isRenamedDisabled = file.hasSuffix(".plist.disabled")
                guard let data = try? Data(contentsOf: URL(fileURLWithPath: fullPath)),
                      let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else {
                    continue
                }

                let label = (plist["Label"] as? String) ?? URL(fileURLWithPath: fullPath).deletingPathExtension().lastPathComponent
                let progArgs = (plist["ProgramArguments"] as? [String]) ?? []
                let program = (plist["Program"] as? String) ?? progArgs.first ?? ""
                let disabledInPlist = (plist["Disabled"] as? Bool) ?? false
                let runAtLoad = (plist["RunAtLoad"] as? Bool) ?? false
                let keepAlive: Bool = {
                    if let b = plist["KeepAlive"] as? Bool { return b }
                    if let d = plist["KeepAlive"] as? [String: Any], !d.isEmpty { return true }
                    return false
                }()

                let (signState, authority) = Self.verifyCodeSignature(binaryPath: program)
                let displayName = Self.prettyName(label: label, programPath: program)
                let attribution = Self.resolveAppAttribution(
                    label: label,
                    program: program,
                    arguments: progArgs,
                    plist: plist,
                    appIndex: appIndex
                )

                items.append(StartupItem(
                    id: fullPath,
                    label: label,
                    displayName: displayName,
                    programPath: program,
                    arguments: progArgs,
                    plistPath: fullPath,
                    domain: domain,
                    isEnabled: !(disabledInPlist || isRenamedDisabled),
                    isRunning: runningLabels.contains(label),
                    runAtLoad: runAtLoad,
                    keepAlive: keepAlive,
                    codeSign: signState,
                    signerAuthority: authority,
                    appName: attribution.appName,
                    appPath: attribution.appPath
                ))
            }
        }

        return items.sorted { a, b in
            if a.codeSign.isRisky != b.codeSign.isRisky { return a.codeSign.isRisky && !b.codeSign.isRisky }
            if a.domain.rawValue != b.domain.rawValue { return a.domain.rawValue < b.domain.rawValue }
            return a.effectiveTitle.localizedCaseInsensitiveCompare(b.effectiveTitle) == .orderedAscending
        }
    }

    // MARK: - Multi-Strategy App Name & Icon Attribution

    private nonisolated static func buildInstalledAppIndex() -> [InstalledAppEntry] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        let roots = [
            "/Applications",
            "/Applications/Utilities",
            "\(home)/Applications",
            "/System/Applications",
            "/System/Applications/Utilities"
        ]
        var result: [InstalledAppEntry] = []
        var seenPaths = Set<String>()
        for root in roots {
            guard let entries = try? fm.contentsOfDirectory(atPath: root) else { continue }
            for entry in entries where entry.hasSuffix(".app") {
                let appPath = (root as NSString).appendingPathComponent(entry)
                guard seenPaths.insert(appPath).inserted else { continue }
                let bundle = Bundle(path: appPath)
                let bid = (bundle?.bundleIdentifier ?? "").lowercased()
                let localized = localizedAppDisplayName(at: appPath)
                let baseName = URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent.lowercased()
                result.append(InstalledAppEntry(
                    bundleID: bid,
                    displayName: localized,
                    bundleBaseName: baseName,
                    appPath: appPath
                ))
            }
        }
        return result
    }

    private nonisolated static func localizedAppDisplayName(at appPath: String) -> String {
        var name = FileManager.default.displayName(atPath: appPath)
        if name.lowercased().hasSuffix(".app") {
            name = String(name.dropLast(4))
        }
        if !name.isEmpty { return name }
        return URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent
    }

    private nonisolated static func enclosingAppPath(in rawPath: String) -> String? {
        guard !rawPath.isEmpty else { return nil }
        if let range = rawPath.range(of: ".app/") {
            return String(rawPath[..<range.upperBound].dropLast())
        }
        if rawPath.hasSuffix(".app") {
            return rawPath
        }
        return nil
    }

    private nonisolated static func resolveAppAttribution(
        label: String,
        program: String,
        arguments: [String],
        plist: [String: Any],
        appIndex: [InstalledAppEntry]
    ) -> (appName: String?, appPath: String?) {
        let fm = FileManager.default

        // 1. Direct enclosing `.app` in programPath or arguments (e.g. `open -a /Applications/Foo.app`)
        for candidate in [program] + arguments {
            if let appPath = enclosingAppPath(in: candidate), fm.fileExists(atPath: appPath) {
                return (localizedAppDisplayName(at: appPath), appPath)
            }
        }

        // 2. AssociatedBundleIdentifiers declared in plist
        var associatedIDs: [String] = []
        if let single = plist["AssociatedBundleIdentifiers"] as? String {
            associatedIDs.append(single)
        } else if let list = plist["AssociatedBundleIdentifiers"] as? [String] {
            associatedIDs.append(contentsOf: list)
        }
        for rawID in associatedIDs {
            let low = rawID.lowercased()
            if let hit = appIndex.first(where: { $0.bundleID == low }) {
                return (hit.displayName, hit.appPath)
            }
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: rawID),
               fm.fileExists(atPath: url.path) {
                return (localizedAppDisplayName(at: url.path), url.path)
            }
        }

        // 3. Match reverse-DNS label against installed App bundle IDs
        let labelLow = label.lowercased()
        let labelParts = labelLow.split(separator: ".").map(String.init)
        if let exact = appIndex.first(where: { !$0.bundleID.isEmpty && ($0.bundleID == labelLow || labelLow.hasPrefix($0.bundleID + ".")) }) {
            return (exact.displayName, exact.appPath)
        }
        if labelParts.count >= 3 {
            // 3-segment product prefix match (e.g. com.tencent.mac.marvis -> com.tencent.mac...)
            let prefix3 = labelParts.prefix(3).joined(separator: ".")
            if let hit = appIndex.first(where: { $0.bundleID == prefix3 || $0.bundleID.hasPrefix(prefix3 + ".") }) {
                return (hit.displayName, hit.appPath)
            }
            // Unique 2-segment vendor match (e.g. com.docker.vmnetd -> Docker.app if Docker is the only com.docker.* app)
            let prefix2 = labelParts.prefix(2).joined(separator: ".")
            if prefix2 != "com.apple" {
                let vendorMatches = appIndex.filter { $0.bundleID.hasPrefix(prefix2 + ".") }
                if vendorMatches.count == 1, let only = vendorMatches.first {
                    return (only.displayName, only.appPath)
                }
            }
        }

        // 4. Token match from Application Support / vendor folder or label product token against installed apps
        let noisyTokens: Set<String> = [
            "com", "org", "net", "io", "cn", "mac", "macos", "osx", "app", "agent",
            "daemon", "helper", "service", "updater", "wake", "launch", "launcher",
            "auto", "autostart", "start", "startup", "client", "server", "cli", "bin", "zsh", "sh", "node", "python"
        ]
        var candidateTokens = Set<String>()
        for part in labelParts where part.count >= 4 && !noisyTokens.contains(part) {
            candidateTokens.insert(part)
        }
        if program.contains("/Application Support/") {
            let comps = (program as NSString).pathComponents
            if let idx = comps.firstIndex(of: "Application Support"), idx + 1 < comps.count {
                let folder = comps[idx + 1].lowercased()
                if folder.count >= 4 && !noisyTokens.contains(folder) {
                    candidateTokens.insert(folder)
                }
            }
        }
        for tok in candidateTokens {
            if let hit = appIndex.first(where: {
                let cleanBase = $0.bundleBaseName.replacingOccurrences(of: " ", with: "")
                return cleanBase == tok || ($0.bundleID.contains(".\(tok)") && tok.count >= 5)
            }) {
                return (hit.displayName, hit.appPath)
            }
        }

        return (nil, nil)
    }

    /// Enables or disables a user-owned LaunchAgent safely via launchctl + plist Disabled flag.
    func setUserAgentEnabled(_ item: StartupItem, enabled: Bool) async -> Result<Void, Error> {
        guard item.domain == .userAgent else {
            return .failure(NSError(
                domain: "PopMac.Startup",
                code: 403,
                userInfo: [NSLocalizedDescriptionKey: "System-level launch items require administrator privileges. Reveal the plist in Finder or manage via System Settings."]
            ))
        }

        let fm = FileManager.default
        let currentURL = URL(fileURLWithPath: item.plistPath)
        var targetURL = currentURL

        // Normalize legacy .plist.disabled naming if encountered
        if enabled && currentURL.path.hasSuffix(".plist.disabled") {
            targetURL = URL(fileURLWithPath: String(currentURL.path.dropLast(".disabled".count)))
            try? fm.moveItem(at: currentURL, to: targetURL)
        }

        guard let data = try? Data(contentsOf: targetURL),
              var plist = try? PropertyListSerialization.propertyList(from: data, options: .mutableContainersAndLeaves, format: nil) as? [String: Any] else {
            return .failure(NSError(
                domain: "PopMac.Startup",
                code: 500,
                userInfo: [NSLocalizedDescriptionKey: "Unable to read plist file."]
            ))
        }

        plist["Disabled"] = !enabled
        do {
            let newData = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try newData.write(to: targetURL, options: .atomic)
        } catch {
            return .failure(error)
        }

        let uid = getuid()
        if enabled {
            _ = await runLaunchctl(["enable", "gui/\(uid)/\(item.label)"])
            _ = await runLaunchctl(["bootstrap", "gui/\(uid)", targetURL.path])
        } else {
            _ = await runLaunchctl(["bootout", "gui/\(uid)", targetURL.path])
            _ = await runLaunchctl(["disable", "gui/\(uid)/\(item.label)"])
        }

        return .success(())
    }

    // MARK: - Safe Orphan (Missing-Binary) Startup Item Cleanup

    /// Validates that a startup item is strictly a third-party orphan plist safe to move to Trash.
    nonisolated static func isSafeOrphanPlist(_ item: StartupItem) -> Bool {
        guard item.codeSign == .missingBinary else { return false }
        let labelLow = item.label.lowercased()
        if labelLow.hasPrefix("com.apple.") { return false }

        let path = URL(fileURLWithPath: item.plistPath).standardizedFileURL.path
        if path.hasPrefix("/System/") { return false }
        guard path.hasSuffix(".plist") || path.hasSuffix(".plist.disabled") else { return false }

        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let allowedPrefixes = [
            "\(home)/Library/LaunchAgents/",
            "/Library/LaunchAgents/",
            "/Library/LaunchDaemons/"
        ]
        return allowedPrefixes.contains { path.hasPrefix($0) }
    }

    /// Moves orphan (missing-binary) startup plists safely to the user's Trash.
    /// User-level agents move directly; system-level plists batch into a single admin prompt.
    func removeOrphanStartupItems(_ items: [StartupItem]) async -> (removed: Int, failed: Int, errorNote: String?) {
        let safeItems = items.filter { Self.isSafeOrphanPlist($0) && FileManager.default.fileExists(atPath: $0.plistPath) }
        guard !safeItems.isEmpty else { return (0, 0, nil) }

        let fm = FileManager.default
        let uid = getuid()
        var removed = 0
        var failed = 0
        var systemItems: [StartupItem] = []

        for item in safeItems {
            if item.domain == .userAgent {
                _ = await runLaunchctl(["bootout", "gui/\(uid)", item.plistPath])
                _ = await runLaunchctl(["disable", "gui/\(uid)/\(item.label)"])
                do {
                    try fm.trashItem(at: URL(fileURLWithPath: item.plistPath), resultingItemURL: nil)
                    removed += 1
                } catch {
                    failed += 1
                }
            } else {
                systemItems.append(item)
            }
        }

        var errorNote: String? = nil
        if !systemItems.isEmpty {
            let trashDir = fm.homeDirectoryForCurrentUser.appendingPathComponent(".Trash").path
            let stamp = Int(Date().timeIntervalSince1970)
            var shellSteps: [String] = []
            for item in systemItems {
                let qPath = Self.shellQuote(item.plistPath)
                let baseName = URL(fileURLWithPath: item.plistPath).lastPathComponent
                let destPath = "\(trashDir)/\(baseName)"
                let altDest = "\(trashDir)/\(stamp)-\(baseName)"
                let qDest = Self.shellQuote(destPath)
                let qAlt = Self.shellQuote(altDest)
                let bootDomain = item.domain == .systemDaemon ? "system" : "gui/\(uid)"
                let step = "/bin/launchctl bootout \(bootDomain) \(qPath) 2>/dev/null || true; " +
                    "if [ -e \(qDest) ]; then /bin/mv \(qPath) \(qAlt) && /usr/sbin/chown \(uid) \(qAlt); " +
                    "else /bin/mv \(qPath) \(qDest) && /usr/sbin/chown \(uid) \(qDest); fi"
                shellSteps.append(step)
            }
            let combined = shellSteps.joined(separator: " ; ")
            let res = await runElevatedShellScript(combined)
            if res.status == 0 {
                removed += systemItems.count
            } else {
                failed += systemItems.count
                errorNote = res.output.isEmpty ? "Administrator authorization cancelled" : res.output
            }
        }

        return (removed, failed, errorNote)
    }

    private nonisolated static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func runElevatedShellScript(_ command: String) async -> (status: Int32, output: String) {
        let escaped = command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let script = "do shell script \"\(escaped)\" with administrator privileges"
        return await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                let pipe = Pipe()
                proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                proc.arguments = ["-e", script]
                proc.standardOutput = pipe
                proc.standardError = pipe
                do {
                    try proc.run()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    proc.waitUntilExit()
                    let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    cont.resume(returning: (proc.terminationStatus, text))
                } catch {
                    cont.resume(returning: (-1, error.localizedDescription))
                }
            }
        }
    }

    // MARK: - Code Signature Verification via Security.framework

    static func verifyCodeSignature(binaryPath: String) -> (CodeSignState, String?) {
        guard !binaryPath.isEmpty else { return (.missingBinary, nil) }
        var resolvedPath = (binaryPath as NSString).expandingTildeInPath
        if !resolvedPath.hasPrefix("/") {
            // Resolve bare command names (e.g. "open", "launchctl") against standard macOS paths
            let searchDirs = ["/usr/bin", "/bin", "/usr/sbin", "/sbin", "/opt/homebrew/bin", "/usr/local/bin"]
            if let found = searchDirs.map({ "\($0)/\(resolvedPath)" }).first(where: { FileManager.default.fileExists(atPath: $0) }) {
                resolvedPath = found
            }
        }
        if !FileManager.default.fileExists(atPath: resolvedPath) {
            return (.missingBinary, nil)
        }
        // If pointing inside an .app bundle, verify the enclosing .app bundle when possible
        if let appBundle = ProcessMonitorCollector.findAppBundle(for: binaryPath),
           FileManager.default.fileExists(atPath: appBundle) {
            resolvedPath = appBundle
        }

        let url = URL(fileURLWithPath: resolvedPath) as CFURL
        var staticCode: SecStaticCode?
        guard SecStaticCodeCreateWithPath(url, SecCSFlags(), &staticCode) == errSecSuccess,
              let code = staticCode else {
            return (.unknown, nil)
        }

        var infoDict: CFDictionary?
        let infoStatus = SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &infoDict)
        if infoStatus == errSecCSUnsigned {
            return (.unsigned, nil)
        }

        let validStatus = SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSBasicValidateOnly), nil)
        if validStatus == errSecCSUnsigned {
            return (.unsigned, nil)
        }

        var authority: String?
        var isAdhoc = false
        if let dict = infoDict as? [String: Any] {
            if let flags = dict[kSecCodeInfoFlags as String] as? UInt32,
               (flags & SecCodeSignatureFlags.adhoc.rawValue) != 0 {
                isAdhoc = true
            }
            if let certs = dict[kSecCodeInfoCertificates as String] as? [SecCertificate],
               let first = certs.first {
                var commonName: CFString?
                if SecCertificateCopyCommonName(first, &commonName) == errSecSuccess, let cn = commonName as String? {
                    authority = cn
                }
            }
        }

        if validStatus != errSecSuccess {
            return (.invalid, authority)
        }
        if isAdhoc {
            return (.adhoc, "Ad-Hoc")
        }
        if let auth = authority, auth.contains("Apple") || auth.contains("Software Signing") {
            return (.apple, auth)
        }
        return (.validThirdParty, authority)
    }

    private static func prettyName(label: String, programPath: String) -> String {
        if let appPath = ProcessMonitorCollector.findAppBundle(for: programPath) {
            return URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent
        }
        if !programPath.isEmpty {
            let last = URL(fileURLWithPath: programPath).lastPathComponent
            if !last.isEmpty && last != "sh" && last != "bash" && last != "zsh" {
                return last
            }
        }
        let parts = label.split(separator: ".")
        return parts.last.map(String.init) ?? label
    }

    private func fetchRunningLaunchLabels() async -> Set<String> {
        let out = await runLaunchctl(["list"])
        var set = Set<String>()
        for line in out.split(separator: "\n") {
            let cols = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            guard cols.count >= 3 else { continue }
            if cols[0] != "-" {
                set.insert(String(cols[2]))
            }
        }
        return set
    }

    private func runLaunchctl(_ args: [String]) async -> String {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: "/bin/launchctl")
                p.arguments = args
                let pipe = Pipe()
                p.standardOutput = pipe
                p.standardError = Pipe()
                do {
                    try p.run()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    p.waitUntilExit()
                    continuation.resume(returning: String(data: data, encoding: .utf8) ?? "")
                } catch {
                    continuation.resume(returning: "")
                }
            }
        }
    }
}
