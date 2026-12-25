import AppKit
import Foundation

struct TCCPrivacyEntry: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let service: String
    let serviceTitle: String
    let client: String
    let icon: String
    let appName: String
    let appPath: String?
    let isInstalled: Bool
    let isCommandLine: Bool
}

struct RiskWhitelistEntry: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let findingID: String
    let title: String
    let category: String
    let targetPath: String?
    var note: String
    let addedAt: Date

    private static let storageKey = "popmac.risk.whitelist.v1"

    func matches(finding: RiskFinding) -> Bool {
        if findingID == finding.id { return true }
        if let myPath = targetPath, !myPath.isEmpty,
           let fPath = finding.targetPath, !fPath.isEmpty {
            let normMine = URL(fileURLWithPath: myPath).standardizedFileURL.path
            let normOther = URL(fileURLWithPath: fPath).standardizedFileURL.path
            if normMine == normOther { return true }
        }
        return false
    }

    func matchesPath(_ path: String) -> Bool {
        guard let myPath = targetPath, !myPath.isEmpty, !path.isEmpty else { return false }
        return URL(fileURLWithPath: myPath).standardizedFileURL.path == URL(fileURLWithPath: path).standardizedFileURL.path
    }

    static func load() -> [RiskWhitelistEntry] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([RiskWhitelistEntry].self, from: data) else {
            return []
        }
        return decoded
    }

    static func save(_ entries: [RiskWhitelistEntry]) {
        if let data = try? JSONEncoder().encode(entries) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

struct RiskScanReport: Codable, Sendable {
    let score: Int
    let baselines: [SecurityBaselineItem]
    let findings: [RiskFinding]
    let tccEntries: [TCCPrivacyEntry]
    let dbStatus: ThreatDatabaseStatus
    let scannedAt: Date
}

actor RiskDetectorService {
    nonisolated static func computeScore(for findings: [RiskFinding]) -> Int {
        var score = 100
        for f in findings {
            switch f.severity {
            case .high: score -= 18
            case .medium: score -= 8
            case .low: score -= 3
            case .safe: break
            }
        }
        return max(15, min(100, score))
    }

    func runFullScan(
        startupItems: [StartupItem],
        ports: [PortEntry],
        processes: [ProcessItem],
        threatIntel: ThreatIntelService,
        whitelist: [RiskWhitelistEntry] = []
    ) async -> RiskScanReport {
        async let baselinesTask = checkBaselines()
        async let cronTask = inspectCronAndShellHooks()
        async let hostsTask = inspectHostsFile()
        async let proxyTask = inspectExternalProxies()
        async let sshTask = inspectSSHAuthorizedKeys()
        async let tccTask = inspectTCCPrivacyPermissions()
        async let dbStatusTask = threatIntel.currentStatus()

        let baselines = await baselinesTask
        let hookFindings = await cronTask
        let hostsFindings = await hostsTask
        let proxyFindings = await proxyTask
        let sshFindings = await sshTask
        let tccEntries = await tccTask
        let dbStatus = await dbStatusTask

        var findings: [RiskFinding] = []
        let baseCat = L10n.t("risk.baselinesTitle")
        let startupCat = L10n.t("nav.startup")
        let portsCat = L10n.t("nav.ports")
        let procCat = L10n.t("res.processes")
        let iocCat = L10n.t("risk.cat.malwareIOC")

        // 1. Baseline weaknesses
        for item in baselines where !item.isProtected {
            let sev: RiskSeverity = (item.id == "sip" || item.id == "gatekeeper") ? .high : .medium
            findings.append(RiskFinding(
                id: "baseline:\(item.id)",
                category: baseCat,
                title: "\(item.title): \(item.statusLabel)",
                detail: item.detail,
                targetPath: nil,
                relatedPID: nil,
                severity: sev,
                suggestion: L10n.t("risk.openSecSettings")
            ))
        }

        // 2. Built-in macOS Malware Family IOC + Elastic YARA + MalwareBazaar Hash Scan on startup items & running processes
        var iocSeen = Set<String>()
        for item in startupItems where item.isEnabled {
            let combined = "\(item.displayName) \(item.label) \(item.programPath) \(item.plistPath)"
            if let fam = ThreatIntelService.matchBuiltinIOC(text: combined) {
                let key = "ioc:startup:\(item.id)"
                if iocSeen.insert(key).inserted {
                    findings.append(RiskFinding(
                        id: key,
                        category: iocCat,
                        title: "\(fam.family): \(item.displayName)",
                        detail: "\(fam.description) · \(item.programPath.isEmpty ? item.plistPath : item.programPath)",
                        targetPath: item.programPath.isEmpty ? item.plistPath : item.programPath,
                        relatedPID: nil,
                        severity: .high,
                        suggestion: L10n.t("risk.gotoStartup")
                    ))
                }
            } else if item.codeSign.isRisky && !item.programPath.isEmpty {
                // Scan risky/unsigned startup binaries against downloaded Elastic YARA & MalwareBazaar hashes
                if let sha = ThreatIntelService.computeSHA256(path: item.programPath),
                   let hashHit = await threatIntel.matchLocalHash(sha) {
                    findings.append(RiskFinding(
                        id: "hash:startup:\(item.id)",
                        category: iocCat,
                        title: "\(hashHit): \(item.displayName)",
                        detail: "SHA-256: \(sha) · \(item.programPath)",
                        targetPath: item.programPath,
                        relatedPID: nil,
                        severity: .high,
                        suggestion: L10n.t("risk.gotoStartup")
                    ))
                } else {
                    let yaraHits = await threatIntel.scanFileWithElasticYARA(path: item.programPath)
                    if let firstHit = yaraHits.first {
                        findings.append(RiskFinding(
                            id: "yara:startup:\(item.id)",
                            category: "Elastic YARA",
                            title: "\(firstHit): \(item.displayName)",
                            detail: item.programPath,
                            targetPath: item.programPath,
                            relatedPID: nil,
                            severity: .high,
                            suggestion: L10n.t("risk.gotoStartup")
                        ))
                    }
                }
            }
        }

        for proc in processes where !proc.executablePath.isEmpty && !proc.isSystemProtected {
            let path = proc.executablePath
            if let fam = ThreatIntelService.matchBuiltinIOC(text: "\(proc.name) \(path)") {
                let key = "ioc:proc:\(proc.pid)"
                if iocSeen.insert(key).inserted {
                    findings.append(RiskFinding(
                        id: key,
                        category: iocCat,
                        title: "\(fam.family): \(proc.name) (PID \(proc.pid))",
                        detail: "\(fam.description) · \(path)",
                        targetPath: path,
                        relatedPID: proc.pid,
                        severity: .high,
                        suggestion: L10n.t("ai.howToFix")
                    ))
                }
            }
        }

        // 3. Risky startup items (signature issues)
        for item in startupItems where item.isEnabled {
            switch item.codeSign {
            case .invalid:
                findings.append(RiskFinding(
                    id: "startup:invalid:\(item.id)",
                    category: startupCat,
                    title: "\(item.codeSign.localizedTitle): \(item.displayName)",
                    detail: "\(item.programPath) (\(item.plistPath))",
                    targetPath: item.programPath.isEmpty ? item.plistPath : item.programPath,
                    relatedPID: nil,
                    severity: .high,
                    suggestion: L10n.t("risk.gotoStartup")
                ))
            case .unsigned:
                findings.append(RiskFinding(
                    id: "startup:unsigned:\(item.id)",
                    category: startupCat,
                    title: "\(item.codeSign.localizedTitle): \(item.displayName)",
                    detail: item.programPath,
                    targetPath: item.programPath.isEmpty ? item.plistPath : item.programPath,
                    relatedPID: nil,
                    severity: .medium,
                    suggestion: L10n.t("risk.gotoStartup")
                ))
            default:
                // Missing-binary orphan LaunchAgents are cleanup items managed in Startup Items,
                // not active malware/security threats, so we keep Risk Detection high-signal.
                break
            }
        }

        // 4. Suspicious processes running from /tmp or ~/Downloads
        for proc in processes where !proc.executablePath.isEmpty {
            let path = proc.executablePath
            let inTmp = path.hasPrefix("/tmp/") || path.hasPrefix("/private/tmp/") || path.hasPrefix("/var/tmp/") || path.hasPrefix("/private/var/tmp/")
            if inTmp {
                findings.append(RiskFinding(
                    id: "proc:tmp:\(proc.pid)",
                    category: procCat,
                    title: "/tmp process: \(proc.name) (PID \(proc.pid))",
                    detail: path,
                    targetPath: path,
                    relatedPID: proc.pid,
                    severity: .high,
                    suggestion: L10n.t("ai.howToFix")
                ))
            }
        }

        // 5. Open Ports & Network Intrusion Attack-Surface Audit
        let firewallProtected = baselines.first(where: { $0.id == "firewall" })?.isProtected ?? true
        let highIntrusionPorts: [Int: String] = [
            21: "FTP (Plaintext)",
            23: "Telnet (Plaintext)",
            445: "SMB File Sharing",
            2375: "Docker API (No TLS · Root RCE)",
            3389: "RDP Remote Desktop",
            5555: "ADB Remote Debug",
            5900: "VNC Screen Sharing",
            5901: "VNC Screen Sharing",
            6379: "Redis (Unauth RCE Risk)",
            9222: "Chrome Remote Debug",
            9229: "Node.js Remote Inspector",
            11211: "Memcached (Unauth)",
            27017: "MongoDB (Unauth Risk)"
        ]
        let mediumIntrusionPorts: [Int: String] = [
            22: "SSH Remote Login",
            548: "AFP File Sharing",
            1080: "SOCKS Proxy",
            2181: "ZooKeeper",
            3306: "MySQL",
            4040: "ngrok Tunnel Console",
            5037: "Android ADB Server",
            5432: "PostgreSQL",
            5672: "RabbitMQ",
            7890: "HTTP/SOCKS Proxy (LAN Open)",
            8888: "Jupyter Notebook",
            9092: "Kafka",
            9200: "Elasticsearch",
            10808: "Proxy (LAN Open)",
            11434: "Ollama Local LLM",
            15672: "RabbitMQ Management",
            21115: "RustDesk Remote",
            21116: "RustDesk Remote",
            21117: "RustDesk Remote"
        ]
        let benignAppleExposedProcs: Set<String> = [
            "controlce", "controlcenter", "rapportd", "airplayxpchelper", "mDNSResponder", "mdnsresponder", "sharingd"
        ]

        var reportedPorts = Set<String>()
        var otherExposedEntries: [PortEntry] = []

        for entry in ports where entry.isListening && entry.isExposedAllInterfaces {
            let key = "\(entry.port):\(entry.pid)"
            if reportedPorts.contains(key) { continue }

            if let desc = highIntrusionPorts[entry.port] {
                reportedPorts.insert(key)
                let fwNote = firewallProtected ? "" : " · \(L10n.t("risk.port.firewallOffNote"))"
                findings.append(RiskFinding(
                    id: "port:exposed:\(key)",
                    category: portsCat,
                    title: L10n.fmt("risk.port.highTitle", entry.port, desc),
                    detail: "\(entry.processName) (PID \(entry.pid)) · \(entry.localAddress)\(fwNote)",
                    targetPath: entry.executablePath.isEmpty ? nil : entry.executablePath,
                    relatedPID: entry.pid,
                    severity: .high,
                    suggestion: L10n.t("risk.port.intrusionAdvice")
                ))
            } else if let desc = mediumIntrusionPorts[entry.port] {
                reportedPorts.insert(key)
                let sev: RiskSeverity = firewallProtected ? .medium : .high
                let fwNote = firewallProtected ? "" : " · \(L10n.t("risk.port.firewallOffNote"))"
                findings.append(RiskFinding(
                    id: "port:exposed:\(key)",
                    category: portsCat,
                    title: L10n.fmt("risk.port.medTitle", entry.port, desc),
                    detail: "\(entry.processName) (PID \(entry.pid)) · \(entry.localAddress)\(fwNote)",
                    targetPath: entry.executablePath.isEmpty ? nil : entry.executablePath,
                    relatedPID: entry.pid,
                    severity: sev,
                    suggestion: L10n.t("risk.port.intrusionAdvice")
                ))
            } else if !benignAppleExposedProcs.contains(entry.processName.lowercased()) {
                reportedPorts.insert(key)
                otherExposedEntries.append(entry)
            }
        }

        if !otherExposedEntries.isEmpty {
            let preview = otherExposedEntries
                .sorted { $0.port < $1.port }
                .prefix(6)
                .map { "\($0.port) (\($0.processName))" }
                .joined(separator: ", ")
            let suffix = otherExposedEntries.count > 6 ? " +\(otherExposedEntries.count - 6)" : ""
            let fwNote = firewallProtected ? "" : " · \(L10n.t("risk.port.firewallOffNote"))"
            findings.append(RiskFinding(
                id: "port:exposed:other_summary",
                category: portsCat,
                title: L10n.fmt("risk.port.otherExposedTitle", otherExposedEntries.count),
                detail: "\(preview)\(suffix)\(fwNote)",
                targetPath: nil,
                relatedPID: nil,
                severity: firewallProtected ? .low : .medium,
                suggestion: L10n.t("risk.port.intrusionAdvice")
            ))
        }

        // 6. Cron, Shell RC, /etc/hosts, External Proxy & SSH Authorized Keys
        findings.append(contentsOf: hookFindings)
        findings.append(contentsOf: hostsFindings)
        findings.append(contentsOf: proxyFindings)
        findings.append(contentsOf: sshFindings)

        // 7. TCC Privacy Database Ghost Residuals (uninstalled apps still lingering in macOS TCC.db)
        let ghostEntries = tccEntries.filter { !$0.isInstalled }
        let ghostByClient = Dictionary(grouping: ghostEntries, by: \.client)
        if !ghostByClient.isEmpty {
            let ghostNames = ghostByClient.values
                .compactMap { $0.first?.appName }
                .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            let preview = ghostNames.prefix(6).joined(separator: ", ")
            let suffix = ghostNames.count > 6 ? " +\(ghostNames.count - 6)" : ""
            findings.append(RiskFinding(
                id: "tcc:ghost_residuals",
                category: L10n.t("security.tab.privacy"),
                title: L10n.fmt("risk.tcc.ghostFindingTitleFmt", ghostByClient.count),
                detail: "\(preview)\(suffix)",
                targetPath: nil,
                relatedPID: nil,
                severity: ghostByClient.count >= 10 ? .medium : .low,
                suggestion: L10n.t("risk.tcc.ghostFindingAdvice")
            ))
        }

        // 8. Orphan Startup LaunchAgents left behind by uninstalled apps
        let orphanStartups = startupItems.filter { StartupManagerService.isSafeOrphanPlist($0) }
        if !orphanStartups.isEmpty {
            let preview = orphanStartups.prefix(5).map(\.effectiveTitle).joined(separator: ", ")
            let suffix = orphanStartups.count > 5 ? " +\(orphanStartups.count - 5)" : ""
            findings.append(RiskFinding(
                id: "startup:orphan_plists",
                category: startupCat,
                title: L10n.fmt("risk.startup.orphanFindingTitleFmt", orphanStartups.count),
                detail: "\(preview)\(suffix)",
                targetPath: nil,
                relatedPID: nil,
                severity: .low,
                suggestion: L10n.t("risk.startup.orphanFindingAdvice")
            ))
        }

        // Filter out user-whitelisted trusted items so they no longer alert or penalize score
        if !whitelist.isEmpty {
            findings.removeAll { finding in
                whitelist.contains { $0.matches(finding: finding) }
            }
        }
        findings.sort { $0.severity > $1.severity }

        let score = Self.computeScore(for: findings)

        return RiskScanReport(
            score: score,
            baselines: baselines,
            findings: findings,
            tccEntries: tccEntries,
            dbStatus: dbStatus,
            scannedAt: Date()
        )
    }

    private func checkBaselines() async -> [SecurityBaselineItem] {
        async let sipOut = runCmd("/usr/bin/csrutil", ["status"])
        async let gkOut = runCmd("/usr/sbin/spctl", ["--status"])
        async let fwOut = runCmd("/usr/libexec/ApplicationFirewall/socketfilterfw", ["--getglobalstate"])

        let sip = await sipOut
        let gk = await gkOut
        let fw = await fwOut

        let sipEnabled = sip.lowercased().contains("enabled")
        let gkEnabled = gk.lowercased().contains("assessments enabled")
        let fwEnabled = fw.lowercased().contains("enabled") || fw.lowercased().contains("state = 1") || fw.lowercased().contains("state = 2")
        let xp = ThreatIntelService.readXProtectInfo()

        let xpBadge: String
        if let v = xp.version, xp.ruleCount > 0 {
            xpBadge = "v\(v) · \(xp.ruleCount) YARA"
        } else if let v = xp.version {
            xpBadge = "v\(v)"
        } else {
            xpBadge = L10n.t("risk.base.installed")
        }

        return [
            SecurityBaselineItem(
                id: "sip",
                title: L10n.t("risk.base.sipTitle"),
                statusLabel: sipEnabled ? L10n.t("risk.base.enabled") : L10n.t("risk.base.disabled"),
                detail: sipEnabled ? L10n.t("risk.base.sipOn") : L10n.t("risk.base.sipOff"),
                isProtected: sipEnabled,
                icon: "lock.shield.fill"
            ),
            SecurityBaselineItem(
                id: "gatekeeper",
                title: L10n.t("risk.base.gkTitle"),
                statusLabel: gkEnabled ? L10n.t("risk.base.enabled") : L10n.t("risk.base.disabled"),
                detail: gkEnabled ? L10n.t("risk.base.gkOn") : L10n.t("risk.base.gkOff"),
                isProtected: gkEnabled,
                icon: "checkmark.seal.fill"
            ),
            SecurityBaselineItem(
                id: "firewall",
                title: L10n.t("risk.base.fwTitle"),
                statusLabel: fwEnabled ? L10n.t("risk.base.enabled") : L10n.t("risk.base.disabled"),
                detail: fwEnabled ? L10n.t("risk.base.fwOn") : L10n.t("risk.base.fwOff"),
                isProtected: fwEnabled,
                icon: "flame.fill"
            ),
            SecurityBaselineItem(
                id: "xprotect",
                title: L10n.t("risk.base.xpTitle"),
                statusLabel: xpBadge,
                detail: L10n.t("risk.base.xpDetail"),
                isProtected: true,
                icon: "ant.circle.fill"
            )
        ]
    }

    // MARK: - /etc/hosts Hijack Audit

    private func inspectHostsFile() async -> [RiskFinding] {
        guard let text = try? String(contentsOfFile: "/etc/hosts", encoding: .utf8) else { return [] }
        let sensitiveDomains = ["apple.com", "icloud.com", "google.com", "github.com", "virustotal.com", "alipay.com", "wechat.com", "paypal.com", "stripe.com", "binance.com", "coinbase.com"]
        var hijackLines: [String] = []

        for rawLine in text.split(separator: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let clean = line.split(separator: "#").first.map(String.init) ?? line
            let parts = clean.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            guard parts.count >= 2 else { continue }
            let ip = parts[0]
            let hosts = parts.dropFirst().map { $0.lowercased() }
            let isLoopback = (ip == "127.0.0.1" || ip == "::1" || ip == "0.0.0.0" || ip == "255.255.255.255")

            for host in hosts {
                if host == "localhost" || host == "broadcasthost" || host.hasSuffix(".local") || host.hasSuffix(".test") {
                    continue
                }
                let isSensitive = sensitiveDomains.contains { host == $0 || host.hasSuffix(".\($0)") }
                if isSensitive {
                    hijackLines.append("\(ip) → \(host)")
                } else if !isLoopback && !ip.hasPrefix("10.") && !ip.hasPrefix("192.168.") && !ip.hasPrefix("172.") {
                    // External public IP override in /etc/hosts
                    hijackLines.append("\(ip) → \(host)")
                }
            }
        }

        guard !hijackLines.isEmpty else { return [] }
        return [RiskFinding(
            id: "net:hosts-hijack",
            category: L10n.t("risk.cat.network"),
            title: L10n.fmt("risk.hostsHijackTitle", hijackLines.count),
            detail: hijackLines.prefix(4).joined(separator: " ; "),
            targetPath: "/etc/hosts",
            relatedPID: nil,
            severity: .medium,
            suggestion: L10n.t("risk.hostsHijackAdvice")
        )]
    }

    // MARK: - Suspicious External Proxy Audit

    private func inspectExternalProxies() async -> [RiskFinding] {
        let out = await runCmd("/usr/sbin/scutil", ["--proxy"])
        guard !out.isEmpty else { return [] }

        var kv: [String: String] = [:]
        for line in out.split(separator: "\n") {
            let parts = line.split(separator: ":", maxSplits: 1)
            if parts.count == 2 {
                kv[parts[0].trimmingCharacters(in: .whitespaces)] = parts[1].trimmingCharacters(in: .whitespaces)
            }
        }

        let proxyChecks: [(enable: String, host: String, port: String, label: String)] = [
            ("HTTPEnable", "HTTPProxy", "HTTPPort", "HTTP"),
            ("HTTPSEnable", "HTTPSProxy", "HTTPSPort", "HTTPS"),
            ("SOCKSEnable", "SOCKSProxy", "SOCKSPort", "SOCKS")
        ]

        var externalProxies: [String] = []
        for check in proxyChecks {
            if kv[check.enable] == "1", let host = kv[check.host], !host.isEmpty {
                let lower = host.lowercased()
                let isLocal = lower == "127.0.0.1" || lower == "localhost" || lower == "::1" || lower.hasPrefix("192.168.") || lower.hasPrefix("10.")
                if !isLocal {
                    let port = kv[check.port] ?? ""
                    externalProxies.append("\(check.label) \(host):\(port)")
                }
            }
        }

        guard !externalProxies.isEmpty else { return [] }
        return [RiskFinding(
            id: "net:external-proxy",
            category: L10n.t("risk.cat.network"),
            title: L10n.t("risk.proxyTitle"),
            detail: externalProxies.joined(separator: " · "),
            targetPath: nil,
            relatedPID: nil,
            severity: .high,
            suggestion: L10n.t("risk.proxyAdvice")
        )]
    }

    // MARK: - SSH Authorized Keys Audit

    private func inspectSSHAuthorizedKeys() async -> [RiskFinding] {
        let authPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".ssh/authorized_keys").path
        guard let text = try? String(contentsOfFile: authPath, encoding: .utf8) else { return [] }
        let keys = text
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
        guard !keys.isEmpty else { return [] }

        let previews = keys.prefix(3).map { line -> String in
            let parts = line.split(separator: " ")
            if parts.count >= 3 { return String(parts[2]) }
            return String(line.prefix(36)) + "..."
        }
        return [RiskFinding(
            id: "ssh:authorized_keys",
            category: "SSH",
            title: L10n.fmt("risk.sshKeysTitle", keys.count),
            detail: previews.joined(separator: " · "),
            targetPath: authPath,
            relatedPID: nil,
            severity: .low,
            suggestion: L10n.t("risk.sshKeysAdvice")
        )]
    }

    // MARK: - High-Risk TCC Privacy Permissions Audit (System & User TCC.db)

    nonisolated static func tccUtilServiceName(for kTCCService: String) -> String? {
        switch kTCCService {
        case "kTCCServiceSystemPolicyAllFiles": return "SystemPolicyAllFiles"
        case "kTCCServiceScreenCapture": return "ScreenCapture"
        case "kTCCServiceAccessibility": return "Accessibility"
        case "kTCCServiceListenEvent": return "ListenEvent"
        default: return nil
        }
    }

    nonisolated static func privacySettingsURLString(for serviceOrFilter: String) -> String {
        switch serviceOrFilter {
        case "kTCCServiceSystemPolicyAllFiles":
            return "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
        case "kTCCServiceScreenCapture":
            return "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
        case "kTCCServiceAccessibility":
            return "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        case "kTCCServiceListenEvent":
            return "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
        default:
            return "x-apple.systempreferences:com.apple.preference.security?Privacy"
        }
    }

    @MainActor
    static func openTCCPrivacyPane(for serviceOrFilter: String) {
        if let url = URL(string: privacySettingsURLString(for: serviceOrFilter)) {
            NSWorkspace.shared.open(url)
        }
    }

    /// Re-queries only TCC.db (fast ~20ms) for live companion panel & post-revoke refresh.
    func refreshTCCEntriesOnly() async -> [TCCPrivacyEntry] {
        await inspectTCCPrivacyPermissions()
    }

    /// Revokes selected TCC permissions for currently-installed apps via official `/usr/bin/tccutil reset`.
    /// Falls back to a single macOS administrator prompt if system-level TCC requires elevation.
    func revokeInstalledTCCPermissions(items: [(client: String, services: [String])]) async -> (succeeded: Int, failed: Int, errorNote: String?) {
        var pairs: [(serviceName: String, bundleID: String)] = []
        for item in items {
            let cleanBid = Self.stripTeamIDPrefix(item.client)
            guard !cleanBid.hasPrefix("/") else { continue }
            for srv in item.services {
                if let utilName = Self.tccUtilServiceName(for: srv) {
                    pairs.append((utilName, cleanBid))
                }
            }
        }
        guard !pairs.isEmpty else { return (0, 0, nil) }

        var succeeded = 0
        var needsAdmin: [(serviceName: String, bundleID: String)] = []
        var hardFailed = 0

        for pair in pairs {
            let res = await runCmdWithStatus("/usr/bin/tccutil", ["reset", pair.serviceName, pair.bundleID])
            if res.status == 0 {
                succeeded += 1
            } else if res.output.contains("-10814") || res.output.lowercased().contains("no such bundle") {
                hardFailed += 1
            } else {
                needsAdmin.append(pair)
            }
        }

        var errorNote: String? = nil
        if !needsAdmin.isEmpty {
            let cmds = needsAdmin.map { "/usr/bin/tccutil reset \($0.serviceName) \(Self.shellQuote($0.bundleID))" }
            let joined = cmds.joined(separator: " ; ")
            let adminRes = await runElevatedShellScript(joined)
            if adminRes.status == 0 {
                succeeded += needsAdmin.count
            } else {
                hardFailed += needsAdmin.count
                errorNote = adminRes.output.isEmpty ? "Authorization cancelled or failed" : adminRes.output
            }
        }

        return (succeeded, hardFailed, errorNote)
    }

    /// Resets an entire TCC category via official `/usr/bin/tccutil reset <Service>`.
    /// Strictly refuses Full Disk Access (`kTCCServiceSystemPolicyAllFiles`) to prevent self-lockout.
    func resetTCCCategory(service: String) async -> (ok: Bool, errorNote: String?) {
        guard service != "kTCCServiceSystemPolicyAllFiles",
              let utilName = Self.tccUtilServiceName(for: service) else {
            return (false, "Unsupported or protected category")
        }
        let direct = await runCmdWithStatus("/usr/bin/tccutil", ["reset", utilName])
        if direct.status == 0 {
            return (true, nil)
        }
        let elevated = await runElevatedShellScript("/usr/bin/tccutil reset \(utilName)")
        if elevated.status == 0 {
            return (true, nil)
        }
        return (false, elevated.output.isEmpty ? direct.output : elevated.output)
    }

    private nonisolated static func stripTeamIDPrefix(_ client: String) -> String {
        let segments = client.split(separator: ".")
        if segments.count >= 3, segments[0].count == 10,
           segments[0].allSatisfy({ $0.isUppercase || $0.isNumber }) {
            return segments.dropFirst().joined(separator: ".")
        }
        return client
    }

    private nonisolated static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func runCmdWithStatus(_ path: String, _ args: [String]) async -> (status: Int32, output: String) {
        await withCheckedContinuation { cont in
            let proc = Process()
            let pipe = Pipe()
            proc.executableURL = URL(fileURLWithPath: path)
            proc.arguments = args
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

    private func runElevatedShellScript(_ command: String) async -> (status: Int32, output: String) {
        let escaped = command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let script = "do shell script \"\(escaped)\" with administrator privileges"
        return await runCmdWithStatus("/usr/bin/osascript", ["-e", script])
    }

    /// Attempts to turn on the built-in macOS Application Firewall via administrator authorization,
    /// then re-verifies live state with `socketfilterfw --getglobalstate`.
    func enableApplicationFirewall() async -> (succeeded: Bool, message: String) {
        let res = await runElevatedShellScript("/usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on")
        let verify = await runCmd("/usr/libexec/ApplicationFirewall/socketfilterfw", ["--getglobalstate"])
        let lower = verify.lowercased()
        let isEnabled = lower.contains("enabled") || lower.contains("state = 1") || lower.contains("state = 2")
        if isEnabled {
            return (true, L10n.t("risk.fw.enableSuccess"))
        }
        let detail = res.output.trimmingCharacters(in: .whitespacesAndNewlines)
        if detail.isEmpty {
            return (false, L10n.t("risk.fw.enableFailed"))
        }
        return (false, "\(L10n.t("risk.fw.enableFailed")) (\(detail))")
    }

    private func inspectTCCPrivacyPermissions() async -> [TCCPrivacyEntry] {
        let services: [(key: String, titleKey: String, icon: String)] = [
            ("kTCCServiceSystemPolicyAllFiles", "risk.tcc.fda", "externaldrive.badge.checkmark"),
            ("kTCCServiceScreenCapture", "risk.tcc.screen", "rectangle.dashed.badge.record"),
            ("kTCCServiceAccessibility", "risk.tcc.accessibility", "figure.arms.open"),
            ("kTCCServiceListenEvent", "risk.tcc.input", "keyboard.badge.eye")
        ]
        let serviceMap = Dictionary(uniqueKeysWithValues: services.map { ($0.key, ($0.titleKey, $0.icon)) })
        let serviceSQL = services.map { "'\($0.key)'" }.joined(separator: ",")

        let dbPaths = [
            "/Library/Application Support/com.apple.TCC/TCC.db",
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/com.apple.TCC/TCC.db").path
        ]

        var entries: [TCCPrivacyEntry] = []
        var seen = Set<String>()
        var resolvedCache: [String: ResolvedTCCClient] = [:]

        // Pre-index Input Methods bundles (not always returned by NSWorkspace.urlForApplication)
        let inputMethodMap = Self.indexInputMethodBundles()

        for dbPath in dbPaths {
            guard FileManager.default.fileExists(atPath: dbPath) else { continue }
            let out = await runCmd(
                "/usr/bin/sqlite3",
                [dbPath, "SELECT service, client FROM access WHERE auth_value = 2 AND service IN (\(serviceSQL));"]
            )
            for rawLine in out.split(separator: "\n") {
                let parts = rawLine.split(separator: "|", maxSplits: 1)
                guard parts.count == 2 else { continue }
                let srv = String(parts[0]).trimmingCharacters(in: .whitespaces)
                let client = String(parts[1]).trimmingCharacters(in: .whitespaces)
                if client.isEmpty || client.hasPrefix("com.apple.") || client.hasPrefix("/System/") { continue }
                guard let meta = serviceMap[srv] else { continue }
                let id = "\(srv)|\(client)"
                if seen.insert(id).inserted {
                    let resolved: ResolvedTCCClient
                    if let cached = resolvedCache[client] {
                        resolved = cached
                    } else {
                        resolved = Self.resolveTCCClient(client, inputMethods: inputMethodMap)
                        resolvedCache[client] = resolved
                    }
                    entries.append(TCCPrivacyEntry(
                        id: id,
                        service: srv,
                        serviceTitle: L10n.t(meta.0),
                        client: client,
                        icon: meta.1,
                        appName: resolved.appName,
                        appPath: resolved.appPath,
                        isInstalled: resolved.isInstalled,
                        isCommandLine: resolved.isCommandLine
                    ))
                }
            }
        }
        return entries.sorted { a, b in
            if a.service != b.service { return a.service < b.service }
            return a.appName.localizedCaseInsensitiveCompare(b.appName) == .orderedAscending
        }
    }

    private struct ResolvedTCCClient {
        let appName: String
        let appPath: String?
        let isInstalled: Bool
        let isCommandLine: Bool
    }

    private static func indexInputMethodBundles() -> [String: URL] {
        var map: [String: URL] = [:]
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let dirs = ["/Library/Input Methods", "\(home)/Library/Input Methods"]
        for dir in dirs {
            guard let items = try? FileManager.default.contentsOfDirectory(atPath: dir) else { continue }
            for item in items where item.hasSuffix(".app") {
                let url = URL(fileURLWithPath: "\(dir)/\(item)")
                if let bid = Bundle(url: url)?.bundleIdentifier {
                    map[bid] = url
                }
            }
        }
        return map
    }

    private static func resolveTCCClient(_ client: String, inputMethods: [String: URL]) -> ResolvedTCCClient {
        let fm = FileManager.default

        // Case 1: Direct file path (e.g. /opt/homebrew/bin/python3.11 or /Applications/Foo.app/...)
        if client.hasPrefix("/") {
            let exists = fm.fileExists(atPath: client)
            // If path is inside an enclosing .app bundle, resolve the .app itself
            if let appRange = client.range(of: ".app", options: .caseInsensitive) {
                let appPath = String(client[..<appRange.upperBound])
                if fm.fileExists(atPath: appPath) {
                    let name = localizedAppName(at: URL(fileURLWithPath: appPath))
                    return ResolvedTCCClient(appName: name, appPath: appPath, isInstalled: true, isCommandLine: false)
                }
            }
            let fileName = URL(fileURLWithPath: client).lastPathComponent
            return ResolvedTCCClient(
                appName: fileName.isEmpty ? client : fileName,
                appPath: exists ? client : nil,
                isInstalled: exists,
                isCommandLine: true
            )
        }

        // Case 2: Bundle ID (possibly Team-ID prefixed like "5ZSL2CJU2T.com.alibaba.dingtalk.mac")
        var candidates: [String] = [client]
        let segments = client.split(separator: ".")
        if segments.count >= 3, segments[0].count == 10,
           segments[0].allSatisfy({ $0.isUppercase || $0.isNumber }) {
            let stripped = segments.dropFirst().joined(separator: ".")
            candidates.append(stripped)
        }

        // Direct LaunchServices / Input Methods lookup
        for bid in candidates {
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bid) {
                return ResolvedTCCClient(
                    appName: localizedAppName(at: url),
                    appPath: url.path,
                    isInstalled: true,
                    isCommandLine: false
                )
            }
            if let url = inputMethods[bid] {
                return ResolvedTCCClient(
                    appName: localizedAppName(at: url),
                    appPath: url.path,
                    isInstalled: true,
                    isCommandLine: false
                )
            }
        }

        // Case 3: Embedded helper / extension bundle ID — walk parent prefixes (e.g. com.parallels.desktop.console -> com.parallels.desktop)
        for bid in candidates {
            var parts = bid.split(separator: ".").map(String.init)
            while parts.count > 2 {
                parts.removeLast()
                let parentBid = parts.joined(separator: ".")
                if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: parentBid) {
                    let parentName = localizedAppName(at: url)
                    let suffix = bid.split(separator: ".").last.map(String.init) ?? ""
                    let display = suffix.isEmpty ? parentName : "\(parentName) (\(suffix))"
                    return ResolvedTCCClient(
                        appName: display,
                        appPath: url.path,
                        isInstalled: true,
                        isCommandLine: false
                    )
                }
                if let url = inputMethods[parentBid] {
                    return ResolvedTCCClient(
                        appName: localizedAppName(at: url),
                        appPath: url.path,
                        isInstalled: true,
                        isCommandLine: false
                    )
                }
            }
        }

        // Case 4: Uninstalled app / stale TCC entry — synthesize a readable name from Bundle ID
        let cleanID = candidates.last ?? client
        let readable = readableNameFromBundleID(cleanID)
        return ResolvedTCCClient(
            appName: readable,
            appPath: nil,
            isInstalled: false,
            isCommandLine: false
        )
    }

    private static func localizedAppName(at url: URL) -> String {
        let display = FileManager.default.displayName(atPath: url.path)
        let cleaned = display.hasSuffix(".app") ? String(display.dropLast(4)) : display
        if !cleaned.isEmpty { return cleaned }
        if let bundle = Bundle(url: url) {
            if let n = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String, !n.isEmpty { return n }
            if let n = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String, !n.isEmpty { return n }
        }
        return url.deletingPathExtension().lastPathComponent
    }

    private static func readableNameFromBundleID(_ bundleID: String) -> String {
        let genericTokens: Set<String> = [
            "com", "org", "net", "io", "ai", "cn", "app", "mac", "macos", "desktop",
            "client", "macclient", "helper", "minhelper", "agent", "service", "electron"
        ]
        let parts = bundleID.split(separator: ".").map(String.init)
        // Prefer the last non-generic segment (e.g. com.tencent.xinWeChat -> xinWeChat, com.oray.sunlogin.macclient -> Sunlogin)
        for seg in parts.reversed() {
            if !genericTokens.contains(seg.lowercased()) {
                return seg.prefix(1).uppercased() + seg.dropFirst()
            }
        }
        return parts.last ?? bundleID
    }

    // MARK: - Cron & Shell RC Hooks

    private func inspectCronAndShellHooks() async -> [RiskFinding] {
        var findings: [RiskFinding] = []
        let cronOut = await runCmd("/usr/bin/crontab", ["-l"])
        let activeLines = cronOut
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") && !$0.lowercased().contains("no crontab") }

        if !activeLines.isEmpty {
            let suspicious = activeLines.contains { line in
                let l = line.lowercased()
                return l.contains("curl ") || l.contains("wget ") || l.contains("base64") || l.contains("/tmp/")
            }
            findings.append(RiskFinding(
                id: "persist:crontab",
                category: "Crontab",
                title: suspicious ? "Suspicious Crontab Remote/Tmp Job" : "Active User Crontab (\(activeLines.count))",
                detail: activeLines.prefix(3).joined(separator: " ; "),
                targetPath: nil,
                relatedPID: nil,
                severity: suspicious ? .high : .low,
                suggestion: "Run `crontab -l` to review scheduled jobs."
            ))
        }

        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let rcFiles = ["\(home)/.zshrc", "\(home)/.bash_profile", "\(home)/.bashrc"]
        for file in rcFiles {
            guard let text = try? String(contentsOfFile: file, encoding: .utf8) else { continue }
            for (idx, line) in text.split(separator: "\n").enumerated() {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.hasPrefix("#") { continue }
                let l = trimmed.lowercased()
                if (l.contains("curl ") || l.contains("wget ")) && (l.contains("| sh") || l.contains("| bash") || l.contains("| zsh")) {
                    findings.append(RiskFinding(
                        id: "shell:\(file):\(idx)",
                        category: "Shell RC",
                        title: "Remote pipe-to-shell in \(URL(fileURLWithPath: file).lastPathComponent)",
                        detail: "Line \(idx + 1): \(String(trimmed.prefix(120)))",
                        targetPath: file,
                        relatedPID: nil,
                        severity: .high,
                        suggestion: "Review and remove piped remote shell execution from your RC file."
                    ))
                }
            }
        }
        return findings
    }

    private func runCmd(_ path: String, _ args: [String]) async -> String {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: path)
                p.arguments = args
                let outPipe = Pipe()
                let errPipe = Pipe()
                p.standardOutput = outPipe
                p.standardError = errPipe
                do {
                    try p.run()
                    let d1 = outPipe.fileHandleForReading.readDataToEndOfFile()
                    let d2 = errPipe.fileHandleForReading.readDataToEndOfFile()
                    p.waitUntilExit()
                    let combined = (String(data: d1, encoding: .utf8) ?? "") + "\n" + (String(data: d2, encoding: .utf8) ?? "")
                    continuation.resume(returning: combined.trimmingCharacters(in: .whitespacesAndNewlines))
                } catch {
                    continuation.resume(returning: "")
                }
            }
        }
    }

    // MARK: - Markdown Security Audit Report Generator

    nonisolated static func buildMarkdownSecurityReport(
        report: RiskScanReport,
        ports: [PortEntry],
        deepScan: DeepMalwareScanResult?,
        whitelist: [RiskWhitelistEntry]
    ) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let nowStr = df.string(from: Date())
        let scanStr = df.string(from: report.scannedAt)
        let osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        let hostName = Host.current().localizedName ?? ProcessInfo.processInfo.hostName

        let highCount = report.findings.filter { $0.severity == .high }.count
        let medCount = report.findings.filter { $0.severity == .medium }.count
        let lowCount = report.findings.filter { $0.severity == .low }.count
        let exposedPorts = ports.filter { $0.isListening && $0.isExposedAllInterfaces }.sorted { $0.port < $1.port }
        let localPortsCount = ports.filter { $0.isListening && !$0.isExposedAllInterfaces }.count

        var md: [String] = []
        md.append("# PopMac Security Audit Report")
        md.append("")
        md.append("- **Generated At**: \(nowStr)")
        md.append("- **Last Risk Scan**: \(scanStr)")
        md.append("- **Host / macOS**: \(hostName) · \(osVersion)")
        md.append("- **Security Health Score**: **\(report.score) / 100**")
        md.append("- **Active Findings**: High \(highCount) · Medium \(medCount) · Low \(lowCount) · Trusted Whitelist \(whitelist.count)")
        md.append("")

        // 1. Threat Signature Databases
        let db = report.dbStatus
        md.append("## 1. Threat Signature Databases")
        md.append("")
        md.append("| Engine | Coverage | Status |")
        md.append("| --- | --- | --- |")
        md.append("| Apple XProtect | \(db.xprotectYARARuleCount) YARA rules | \(db.xprotectVersion.map { "v\($0)" } ?? "Installed") |")
        md.append("| Elastic macOS YARA | \(db.elasticRuleCount) rules (\(db.elasticFileCount) files) | \(db.elasticUpdatedAt.map { df.string(from: $0) } ?? "Not synced yet") |")
        md.append("| Built-in macOS Malware IOC | \(db.builtinIOCFamilyCount) families | Active |")
        md.append("| Local SHA-256 Hash DB | \(db.malwareBazaarHashCount + db.elasticHashCount) hashes | MalwareBazaar + Elastic |")
        md.append("")

        // 2. macOS Security Baselines
        md.append("## 2. macOS Security Baselines")
        md.append("")
        md.append("| Baseline | Status | Assessment | Detail |")
        md.append("| --- | --- | --- | --- |")
        for item in report.baselines {
            let state = item.isProtected ? "✅ Protected" : "⚠️ Needs Attention"
            md.append("| \(escapeMD(item.title)) | \(escapeMD(item.statusLabel)) | \(state) | \(escapeMD(item.detail)) |")
        }
        md.append("")

        // 3. Open Ports & Network Intrusion Surface
        md.append("## 3. Open Ports & Network Exposure")
        md.append("")
        md.append("- **Listening Ports Total**: \(exposedPorts.count + localPortsCount) (Exposed on All Interfaces: **\(exposedPorts.count)** · Localhost Only: \(localPortsCount))")
        md.append("")
        if exposedPorts.isEmpty {
            md.append("> ✅ No listening ports are currently exposed on `0.0.0.0` / `*` / `::`.")
        } else {
            md.append("| Port | Proto | Bind Address | Process | PID | Executable |")
            md.append("| --- | --- | --- | --- | --- | --- |")
            for p in exposedPorts {
                let exec = p.executablePath.isEmpty ? "-" : "`\(escapeMD(p.executablePath))`"
                md.append("| `\(p.port)` | \(p.proto) | `\(escapeMD(p.localAddress))` | \(escapeMD(p.processName)) | \(p.pid) | \(exec) |")
            }
        }
        md.append("")

        // 4. Deep Risk Findings
        md.append("## 4. Risk Findings (\(report.findings.count))")
        md.append("")
        if report.findings.isEmpty {
            md.append("> ✅ No active security risks detected.")
        } else {
            for (idx, f) in report.findings.enumerated() {
                md.append("### \(idx + 1). [\(f.severity.label)] \(f.title)")
                md.append("- **Category**: \(f.category)")
                md.append("- **Detail**: `\(f.detail)`")
                if let path = f.targetPath, !path.isEmpty {
                    md.append("- **Target Path**: `\(path)`")
                }
                md.append("- **Advice**: \(f.suggestion)")
                md.append("")
            }
        }
        md.append("")

        // 5. Deep Malware Scan (YARA + IOC + SHA-256)
        md.append("## 5. Deep Malware Scan (YARA + IOC + SHA-256)")
        md.append("")
        if let deep = deepScan {
            md.append("- **Completed At**: \(df.string(from: deep.completedAt)) (\(String(format: "%.1fs", deep.elapsedSeconds))\(deep.wasCancelled ? " · Cancelled" : ""))")
            md.append("- **Scanned Targets**: **\(deep.scannedFiles) / \(deep.totalFiles)** (Active Processes: \(deep.procCount) · Startup Items: \(deep.startupCount) · Applications: \(deep.appsCount) · Downloads: \(deep.downloadsCount))")
            md.append("- **Engines Used**: \(deep.yaraRuleCount) Elastic YARA rules · \(deep.hashDBCount) SHA-256 malware hashes · \(db.builtinIOCFamilyCount) Built-in IOC families")
            md.append("")
            if deep.hits.isEmpty {
                md.append("> ✅ Clean — 0 malware signatures matched.")
            } else {
                md.append("| Engine | Threat | Target | Scope | SHA-256 | Path |")
                md.append("| --- | --- | --- | --- | --- | --- |")
                for h in deep.hits {
                    let shortSha = h.sha256.isEmpty ? "-" : "`\(h.sha256.prefix(16))...`"
                    md.append("| \(escapeMD(h.engine)) | \(escapeMD(h.threatName)) | \(escapeMD(h.displayName)) | \(escapeMD(h.scope.title)) | \(shortSha) | `\(escapeMD(h.path))` |")
                }
            }
        } else {
            md.append("> ℹ️ Deep Malware Scan has not been executed in this session yet. Click **Full Risk Scan** in PopMac to include binary YARA + SHA-256 results.")
        }
        md.append("")

        // 6. High-Risk TCC Privacy Permissions Audit
        let installedTCC = report.tccEntries.filter(\.isInstalled)
        let ghostTCC = report.tccEntries.filter { !$0.isInstalled }
        let groupedInstalled = Dictionary(grouping: installedTCC, by: \.client)
        let sortedApps = groupedInstalled.values.compactMap { list -> (name: String, client: String, perms: [String])? in
            guard let first = list.first else { return nil }
            let perms = Array(Set(list.map(\.serviceTitle))).sorted()
            return (first.appName, first.client, perms)
        }.sorted { a, b in
            if a.perms.count != b.perms.count { return a.perms.count > b.perms.count }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }

        md.append("## 6. High-Risk Privacy Permissions Audit (TCC)")
        md.append("")
        md.append("- **Active Installed Apps**: \(sortedApps.count) apps (\(installedTCC.count) grants)")
        md.append("- **Hidden `TCC.db` Ghost Records (Uninstalled)**: \(ghostTCC.count) grants")
        md.append("")
        if !sortedApps.isEmpty {
            md.append("| App | Bundle ID / Path | Granted High-Risk Permissions |")
            md.append("| --- | --- | --- |")
            for app in sortedApps {
                md.append("| \(escapeMD(app.name)) | `\(escapeMD(app.client))` | \(escapeMD(app.perms.joined(separator: ", "))) |")
            }
        }
        md.append("")

        // 7. Trusted Risk Whitelist
        if !whitelist.isEmpty {
            md.append("## 7. Trusted Risk Whitelist (\(whitelist.count))")
            md.append("")
            md.append("| Item | Category | Purpose Note | Target Path | Added At |")
            md.append("| --- | --- | --- | --- | --- |")
            for wl in whitelist {
                let note = wl.note.isEmpty ? "-" : escapeMD(wl.note)
                let path = wl.targetPath.map { "`\(escapeMD($0))`" } ?? "-"
                md.append("| \(escapeMD(wl.title)) | \(escapeMD(wl.category)) | \(note) | \(path) | \(df.string(from: wl.addedAt)) |")
            }
            md.append("")
        }

        md.append("---")
        md.append("*Generated locally by PopMac — 100% offline audit, zero user files uploaded.*")
        return md.joined(separator: "\n")
    }

    private nonisolated static func escapeMD(_ text: String) -> String {
        text.replacingOccurrences(of: "|", with: "\\|")
            .replacingOccurrences(of: "\n", with: " ")
    }
}
