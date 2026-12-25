import AppKit
import Foundation
import Security

actor StartupManagerService {
    struct InstalledAppEntry: Sendable {
        let bundleID: String      // lowercased
        let displayName: String   // localized display name without .app
        let bundleBaseName: String // lowercased filename without .app
        let appPath: String
    }

    private static let multiProductVendorPrefixes: Set<String> = [
        "com.apple", "com.tencent", "com.google", "com.microsoft", "com.adobe",
        "com.alibaba", "com.aliyun", "com.bytedance", "com.baidu", "com.netease",
        "com.jetbrains", "com.oracle", "com.amazon", "com.meta", "com.facebook",
        "org.mozilla", "com.cisco", "com.vmware", "com.autodesk", "cn.inke"
    ]

    private static let genericHelperSegments: Set<String> = [
        "daemon", "agent", "helper", "service", "updater", "update", "launcher",
        "launch", "privileged", "privilegedhelper", "vmnetd", "monitor", "sync",
        "uninstall", "uninstaller", "installer", "listen", "listener", "watchdog"
    ]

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

    nonisolated static func resolveAppAttribution(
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
            // Unique 2-segment vendor match only for single-product vendors AND helper-like 3rd segments
            // (e.g. com.docker.vmnetd -> Docker.app, while multi-product vendors NEVER guess)
            let prefix2 = labelParts.prefix(2).joined(separator: ".")
            let thirdPart = labelParts[2]
            if !multiProductVendorPrefixes.contains(prefix2) {
                let vendorMatches = appIndex.filter { $0.bundleID.hasPrefix(prefix2 + ".") }
                if vendorMatches.count == 1, let only = vendorMatches.first {
                    let cleanBase = only.bundleBaseName.replacingOccurrences(of: " ", with: "")
                    let matchesProduct = cleanBase.contains(thirdPart)
                        || thirdPart.contains(cleanBase)
                        || genericHelperSegments.contains(thirdPart)
                        || program.lowercased().contains(cleanBase)
                    if matchesProduct {
                        return (only.displayName, only.appPath)
                    }
                }
            }
        }

        // Never guess via loose substring/token matching (prevents false attribution like com.tencent.Lemon -> com.lemon.lvpro)
        return (nil, nil)
    }

    /// Returns true if a third-party startup plist (user LaunchAgent, global LaunchAgent, or LaunchDaemon)
    /// can be safely enabled/disabled or moved to Trash (strictly blocking Apple /System items).
    nonisolated static func isManageableThirdPartyPlist(_ item: StartupItem) -> Bool {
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

    /// Enables or disables any manageable startup item (user agent directly; global agent & daemon via macOS admin prompt).
    func setUserAgentEnabled(_ item: StartupItem, enabled: Bool) async -> Result<Void, Error> {
        await setItemEnabled(item, enabled: enabled)
    }

    func setItemEnabled(_ item: StartupItem, enabled: Bool) async -> Result<Void, Error> {
        guard Self.isManageableThirdPartyPlist(item) else {
            return .failure(NSError(
                domain: "PopMac.Startup",
                code: 403,
                userInfo: [NSLocalizedDescriptionKey: "Protected Apple/system launch item cannot be modified."]
            ))
        }

        let uid = getuid()
        if item.domain == .userAgent {
            let fm = FileManager.default
            let currentURL = URL(fileURLWithPath: item.plistPath)
            var targetURL = currentURL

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

            if enabled {
                _ = await runLaunchctl(["enable", "gui/\(uid)/\(item.label)"])
                _ = await runLaunchctl(["bootstrap", "gui/\(uid)", targetURL.path])
            } else {
                _ = await runLaunchctl(["bootout", "gui/\(uid)", targetURL.path])
                _ = await runLaunchctl(["disable", "gui/\(uid)/\(item.label)"])
            }
            return .success(())
        }

        // System-level LaunchAgent (/Library/LaunchAgents) or LaunchDaemon (/Library/LaunchDaemons):
        // Single macOS Touch ID / administrator prompt via PlistBuddy + launchctl.
        let cmd = Self.buildElevatedToggleShellCommand(item: item, enabled: enabled, uid: uid)
        let res = await runElevatedShellScript(cmd)
        if res.status == 0 {
            return .success(())
        }
        let msg: String
        if res.output.lowercased().contains("user canceled") || res.output.contains("-128") {
            msg = L10n.t("startup.adminCanceled")
        } else if !res.output.isEmpty {
            msg = res.output
        } else {
            msg = "Failed to update system launch item."
        }
        return .failure(NSError(domain: "PopMac.Startup", code: Int(res.status), userInfo: [NSLocalizedDescriptionKey: msg]))
    }

    nonisolated static func buildElevatedToggleShellCommand(item: StartupItem, enabled: Bool, uid: uid_t) -> String {
        let normPath = URL(fileURLWithPath: item.plistPath).standardizedFileURL.path
        let targetPath = (enabled && normPath.hasSuffix(".plist.disabled"))
            ? String(normPath.dropLast(".disabled".count))
            : normPath
        let qOrig = shellQuote(normPath)
        let qTarget = shellQuote(targetPath)
        let bootDomain = item.domain == .systemDaemon ? "system" : "gui/\(uid)"
        let qServiceTarget = shellQuote("\(bootDomain)/\(item.label)")
        let disabledBool = enabled ? "false" : "true"

        var steps: [String] = []
        if targetPath != normPath {
            steps.append("/bin/mv -- \(qOrig) \(qTarget)")
        }
        steps.append("/usr/bin/chflags nouchg \(qTarget) 2>/dev/null || true")
        steps.append("(/usr/libexec/PlistBuddy -c 'Set :Disabled \(disabledBool)' \(qTarget) 2>/dev/null || /usr/libexec/PlistBuddy -c 'Add :Disabled bool \(disabledBool)' \(qTarget))")
        if enabled {
            steps.append("/bin/launchctl enable \(qServiceTarget) 2>/dev/null || true")
            steps.append("/bin/launchctl bootstrap \(bootDomain) \(qTarget) 2>/dev/null || true")
        } else {
            steps.append("/bin/launchctl bootout \(bootDomain) \(qTarget) 2>/dev/null || true")
            steps.append("/bin/launchctl disable \(qServiceTarget) 2>/dev/null || true")
        }
        return steps.joined(separator: " && ")
    }

    // MARK: - Safe Startup Item Cleanup (Orphans & User-Confirmed Third-Party Plists)

    /// Validates that a startup item is strictly a third-party orphan plist safe to move to Trash.
    nonisolated static func isSafeOrphanPlist(_ item: StartupItem) -> Bool {
        guard item.codeSign == .missingBinary else { return false }
        return isManageableThirdPartyPlist(item)
    }

    /// Moves orphan (missing-binary) startup plists safely to the user's Trash.
    func removeOrphanStartupItems(_ items: [StartupItem]) async -> (removed: Int, failed: Int, errorNote: String?) {
        let safeItems = items.filter { Self.isSafeOrphanPlist($0) && FileManager.default.fileExists(atPath: $0.plistPath) }
        return await trashStartupItemsInternal(safeItems)
    }

    /// Moves user-confirmed manageable third-party startup plists (including LaunchDaemons & global LaunchAgents)
    /// safely to the user's Trash after unloading from launchd.
    func removeStartupItems(_ items: [StartupItem]) async -> (removed: Int, failed: Int, errorNote: String?) {
        let safeItems = items.filter { Self.isManageableThirdPartyPlist($0) && FileManager.default.fileExists(atPath: $0.plistPath) }
        return await trashStartupItemsInternal(safeItems)
    }

    private func trashStartupItemsInternal(_ safeItems: [StartupItem]) async -> (removed: Int, failed: Int, errorNote: String?) {
        guard !safeItems.isEmpty else { return (0, 0, nil) }

        let fm = FileManager.default
        let uid = getuid()
        let gid = getgid()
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
            let stamp = "\(Int(Date().timeIntervalSince1970))"
            let combined = Self.buildElevatedTrashStartupCommand(
                items: systemItems,
                trashDir: trashDir,
                uid: uid,
                gid: gid,
                timestampSuffix: stamp
            )
            let res = await runElevatedShellScript(combined)
            for item in systemItems {
                if !fm.fileExists(atPath: item.plistPath) {
                    removed += 1
                } else {
                    failed += 1
                }
            }
            if failed > 0 {
                if res.output.lowercased().contains("user canceled") || res.output.contains("-128") {
                    errorNote = L10n.t("startup.adminCanceled")
                } else {
                    errorNote = res.output.isEmpty ? "Administrator authorization failed" : res.output
                }
            }
        }

        return (removed, failed, errorNote)
    }

    nonisolated static func buildElevatedTrashStartupCommand(
        items: [StartupItem],
        trashDir: String,
        uid: uid_t,
        gid: gid_t,
        timestampSuffix: String
    ) -> String {
        let qTrash = shellQuote(trashDir)
        var lines: [String] = [
            "TRASH_DIR=\(qTrash)",
            "/bin/mkdir -p \"$TRASH_DIR\""
        ]
        for item in items {
            let normPath = URL(fileURLWithPath: item.plistPath).standardizedFileURL.path
            let qPath = shellQuote(normPath)
            let baseName = URL(fileURLWithPath: normPath).lastPathComponent
            let qBase = shellQuote(baseName)
            let qAlt = shellQuote("\(timestampSuffix)-\(baseName)")
            let bootDomain = item.domain == .systemDaemon ? "system" : "gui/\(uid)"
            let qServiceTarget = shellQuote("\(bootDomain)/\(item.label)")
            lines.append("""
            /bin/launchctl bootout \(bootDomain) \(qPath) 2>/dev/null || true
            /bin/launchctl disable \(qServiceTarget) 2>/dev/null || true
            if [ -e \(qPath) ] || [ -L \(qPath) ]; then
              /usr/bin/chflags nouchg \(qPath) 2>/dev/null || true
              DEST="$TRASH_DIR/"\(qBase)
              if [ -e "$DEST" ] || [ -L "$DEST" ]; then
                DEST="$TRASH_DIR/"\(qAlt)
              fi
              /bin/mv -- \(qPath) "$DEST"
              /usr/sbin/chown \(uid):\(gid) "$DEST" 2>/dev/null || true
            fi
            """)
        }
        return lines.joined(separator: "\n")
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
