import CryptoKit
import Foundation

// MARK: - Threat Intelligence Configuration & Models

struct ThreatIntelConfig: Codable, Equatable, Sendable {
    var malwareBazaarAuthKey: String = ""
    var virusTotalAPIKey: String = ""

    private static let storageKey = "popmac.threatintel.config.v1"

    static func load() -> ThreatIntelConfig {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(ThreatIntelConfig.self, from: data) {
            return decoded
        }
        return ThreatIntelConfig()
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}

struct ThreatDatabaseStatus: Codable, Sendable {
    var xprotectVersion: String? = nil
    var xprotectYARARuleCount: Int = 0
    var builtinIOCFamilyCount: Int = ThreatIntelService.builtinFamilies.count
    var elasticFileCount: Int = 0
    var elasticRuleCount: Int = 0
    var elasticHashCount: Int = 0
    var elasticUpdatedAt: Date? = nil
    var malwareBazaarHashCount: Int = 0
    var malwareBazaarUpdatedAt: Date? = nil
}

struct ThreatDBUpdateSummary: Sendable {
    let status: ThreatDatabaseStatus
    let elasticDownloadedFiles: Int
    let elasticParsedRules: Int
    let bazaarAddedHashes: Int
    let bazaarNote: String?
    let errorNote: String?
}

struct HashLookupResult: Sendable {
    let originalPath: String
    let resolvedBinaryPath: String
    let fileSize: Int64
    let sha256: String
    let builtinIOCMatch: String?
    let localHashMatch: String?
    let elasticYARAMatches: [String]
    let malwareBazaarSummary: String
    let malwareBazaarHit: Bool
    let virusTotalSummary: String
    let virusTotalHit: Bool

    var isMalicious: Bool {
        builtinIOCMatch != nil || localHashMatch != nil || !elasticYARAMatches.isEmpty || malwareBazaarHit || virusTotalHit
    }
}

struct BuiltinMalwareFamily: Sendable {
    let family: String
    let description: String
    let indicators: [String] // matched lowercased against label / binary name / path
}

struct ParsedYARARule: Codable, Sendable {
    let name: String
    let threatName: String
    let referenceSampleHash: String?
    let hexNeedles: [String]      // contiguous hex byte sequences (>= 8 bytes = 16 hex chars)
    let asciiNeedles: [String]    // literal strings (>= 6 chars)
    let requireAll: Bool
}

// MARK: - Deep Malware Scan Models

enum DeepMalwareScanScope: String, Codable, CaseIterable, Sendable {
    case processes
    case startup
    case applications
    case downloads

    var title: String {
        switch self {
        case .processes: return L10n.t("risk.deep.scopeProc")
        case .startup: return L10n.t("risk.deep.scopeStartup")
        case .applications: return L10n.t("risk.deep.scopeApps")
        case .downloads: return L10n.t("risk.deep.scopeDownloads")
        }
    }

    var icon: String {
        switch self {
        case .processes: return "cpu"
        case .startup: return "bolt.fill"
        case .applications: return "square.grid.2x2.fill"
        case .downloads: return "arrow.down.circle.fill"
        }
    }
}

struct DeepMalwareScanTarget: Sendable, Hashable {
    let path: String
    let displayName: String
    let scope: DeepMalwareScanScope
    let pid: Int32?
}

struct DeepMalwareScanProgress: Sendable {
    let phaseLabel: String
    let scannedFiles: Int
    let totalFiles: Int
    let currentScope: DeepMalwareScanScope?
    let currentPath: String
    let hitsCount: Int
    let procCount: Int
    let startupCount: Int
    let appsCount: Int
    let downloadsCount: Int
    let elapsedSeconds: Double

    var fraction: Double {
        guard totalFiles > 0 else { return 0 }
        return min(1.0, Double(scannedFiles) / Double(totalFiles))
    }
}

struct DeepMalwareScanHit: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let scope: DeepMalwareScanScope
    let displayName: String
    let path: String
    let sha256: String
    let engine: String
    let threatName: String
    let detail: String
    let pid: Int32?
}

struct DeepMalwareScanResult: Codable, Sendable {
    let scannedFiles: Int
    let totalFiles: Int
    let procCount: Int
    let startupCount: Int
    let appsCount: Int
    let downloadsCount: Int
    let yaraRuleCount: Int
    let hashDBCount: Int
    let elapsedSeconds: Double
    let wasCancelled: Bool
    let completedAt: Date
    let hits: [DeepMalwareScanHit]
}

private struct StoredElasticDB: Codable {
    let updatedAt: Date
    let fileCount: Int
    let rules: [ParsedYARARule]
}

private struct StoredBazaarDB: Codable {
    let updatedAt: Date
    let hashes: [String: String] // lowercased sha256 -> signature / family
}

// MARK: - Threat Intelligence & Updatable Signature Service

actor ThreatIntelService {
    /// Curated offline seed of high-prevalence macOS malware & adware families (Objective-See / Elastic / Apple XProtect aligned).
    static let builtinFamilies: [BuiltinMalwareFamily] = [
        BuiltinMalwareFamily(family: "AMOS / Atomic Stealer", description: "macOS Keychain & browser credential stealer", indicators: ["atomicstealer", "amos_stealer", "poseidon_stealer", "osascript -e 'display dialog"]),
        BuiltinMalwareFamily(family: "Adload", description: "Persistent macOS adware / MITM proxy trojan", indicators: ["com.adload", "searchmarquis", "searchbaron", "chilltab", "anysearchmanager"]),
        BuiltinMalwareFamily(family: "Shlayer", description: "Fake Flash installer & dropper trojan", indicators: ["shlayer", "adobe_flash_install", "flashplayer_install"]),
        BuiltinMalwareFamily(family: "XCSSET", description: "Xcode project infector & Safari/notes stealer", indicators: ["xcsset", "replicator.app", "pods_project_hook"]),
        BuiltinMalwareFamily(family: "Pirrit", description: "Persistent macOS adware agent", indicators: ["com.pirrit", "pirritdesktop", "targeting.osx"]),
        BuiltinMalwareFamily(family: "Bundlore", description: "Malicious adware bundler", indicators: ["bundlore", "mminstall", "installcore"]),
        BuiltinMalwareFamily(family: "Genieo", description: "Browser hijacker & search injector", indicators: ["com.genieo", "genieoinnovation", "installmac"]),
        BuiltinMalwareFamily(family: "BeaverTail", description: "Crypto wallet & browser stealer targeting developers", indicators: ["beavertail", "invisibleferret"]),
        BuiltinMalwareFamily(family: "Banshee Stealer", description: "macOS infostealer targeting Keychain & wallets", indicators: ["bansheestealer", "banshee_stealer"]),
        BuiltinMalwareFamily(family: "Cuckoo Stealer", description: "Mach-O spyware & infostealer", indicators: ["cuckoostealer", "dumpmedia_stealer"]),
        BuiltinMalwareFamily(family: "SilverSparrow", description: "Dual-arch Apple Silicon suspicious updater payload", indicators: ["com.init_verx", "verx_updater", "silversparrow"]),
        BuiltinMalwareFamily(family: "OSX.Dok", description: "Certificate-installing MITM trojan", indicators: ["osx.dok", "dokument.zip", "com.apple.dok"]),
        BuiltinMalwareFamily(family: "AppleJeus", description: "Trojanized crypto trading app backdoor", indicators: ["applejeus", "celas_trade", "unioncrypto"]),
        BuiltinMalwareFamily(family: "DazzleSpy", description: "macOS remote access spyware", indicators: ["dazzlespy", "com.apple.softwareupdate.plist.bak"]),
        BuiltinMalwareFamily(family: "AMCleaner / MacKeeper Fake", description: "Scareware / unwanted rogue cleaner", indicators: ["amcleaner", "advancedmaccleaner", "mackeeper.helper", "macautofixer"]),
        BuiltinMalwareFamily(family: "XMRig Cryptominer", description: "Unauthorized CPU/GPU cryptocurrency miner", indicators: ["xmrig", "minergate", "coinhive", "cpuminer"]),
        BuiltinMalwareFamily(family: "Aobo Keylogger", description: "Hidden macOS keystroke logger", indicators: ["aobokeylogger", "com.aobo."]),
        BuiltinMalwareFamily(family: "SwiftBelt / KeychainDump", description: "Post-exploitation credential dumper", indicators: ["swiftbelt", "chainbreaker", "keychaindump"])
    ]

    private var elasticRules: [ParsedYARARule] = []
    private var elasticFileCount: Int = 0
    private var elasticUpdatedAt: Date? = nil
    private var elasticHashes: [String: String] = [:]

    private var bazaarHashes: [String: String] = [:]
    private var bazaarUpdatedAt: Date? = nil

    private let storeDir: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        self.storeDir = appSupport.appendingPathComponent("PopMac/threat-intel", isDirectory: true)
        try? FileManager.default.createDirectory(at: storeDir, withIntermediateDirectories: true)

        // Load persisted local Elastic YARA & MalwareBazaar caches synchronously on actor init
        let elasticURL = storeDir.appendingPathComponent("elastic-yara.json")
        if let data = try? Data(contentsOf: elasticURL),
           let stored = try? JSONDecoder().decode(StoredElasticDB.self, from: data) {
            self.elasticRules = stored.rules
            self.elasticFileCount = stored.fileCount
            self.elasticUpdatedAt = stored.updatedAt
            var hmap: [String: String] = [:]
            for r in stored.rules {
                if let h = r.referenceSampleHash?.lowercased(), h.count == 64 {
                    hmap[h] = r.threatName
                }
            }
            self.elasticHashes = hmap
        }

        let bazaarURL = storeDir.appendingPathComponent("malwarebazaar-hashes.json")
        if let data = try? Data(contentsOf: bazaarURL),
           let stored = try? JSONDecoder().decode(StoredBazaarDB.self, from: data) {
            self.bazaarHashes = stored.hashes
            self.bazaarUpdatedAt = stored.updatedAt
        }
    }

    // MARK: - Status & Apple XProtect YARA Inspection

    func currentStatus() -> ThreatDatabaseStatus {
        let xp = Self.readXProtectInfo()
        return ThreatDatabaseStatus(
            xprotectVersion: xp.version,
            xprotectYARARuleCount: xp.ruleCount,
            builtinIOCFamilyCount: Self.builtinFamilies.count,
            elasticFileCount: elasticFileCount,
            elasticRuleCount: elasticRules.count,
            elasticHashCount: elasticHashes.count,
            elasticUpdatedAt: elasticUpdatedAt,
            malwareBazaarHashCount: bazaarHashes.count,
            malwareBazaarUpdatedAt: bazaarUpdatedAt
        )
    }

    nonisolated static func readXProtectInfo() -> (version: String?, ruleCount: Int, updatedAt: Date?) {
        var version: String? = nil
        var updatedAt: Date? = nil
        let plistPaths = [
            "/Library/Apple/System/Library/CoreServices/XProtect.bundle/Contents/Info.plist",
            "/System/Library/CoreServices/XProtect.bundle/Contents/Info.plist"
        ]
        for path in plistPaths {
            if let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
               let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
               let v = plist["CFBundleShortVersionString"] as? String {
                version = v
                if let attrs = try? FileManager.default.attributesOfItem(atPath: path),
                   let mod = attrs[.modificationDate] as? Date {
                    updatedAt = mod
                }
                break
            }
        }

        var count = 0
        let yaraPaths = [
            "/Library/Apple/System/Library/CoreServices/XProtect.bundle/Contents/Resources/XProtect.yara",
            "/Library/Apple/System/Library/CoreServices/XProtect.bundle/Contents/Resources/XPScripts.yr"
        ]
        for ypath in yaraPaths {
            if let content = try? String(contentsOfFile: ypath, encoding: .utf8) {
                for line in content.split(separator: "\n") {
                    let trimmed = line.trimmingCharacters(in: .whitespaces)
                    if trimmed.hasPrefix("rule ") {
                        count += 1
                    }
                }
            }
        }
        return (version, count, updatedAt)
    }

    // MARK: - Offline IOC / Hash / YARA Fast Matchers

    nonisolated static func matchBuiltinIOC(text: String) -> BuiltinMalwareFamily? {
        let lower = text.lowercased()
        for fam in builtinFamilies {
            for ind in fam.indicators {
                if lower.contains(ind) {
                    return fam
                }
            }
        }
        return nil
    }

    func matchLocalHash(_ sha256: String) -> String? {
        let key = sha256.lowercased()
        if let fam = bazaarHashes[key] {
            return "MalwareBazaar: \(fam)"
        }
        if let fam = elasticHashes[key] {
            return "Elastic Threat DB: \(fam)"
        }
        return nil
    }

    /// Scans a binary file (up to 20 MB) against cached Elastic macOS YARA rules natively in Swift.
    func scanFileWithElasticYARA(path: String) -> [String] {
        guard !elasticRules.isEmpty else { return [] }
        let fm = FileManager.default
        guard let attrs = try? fm.attributesOfItem(atPath: path),
              let ftype = attrs[.type] as? FileAttributeType, ftype == .typeRegular,
              let size = (attrs[.size] as? NSNumber)?.int64Value,
              size > 0, size <= 20 * 1024 * 1024,
              let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe) else {
            return []
        }
        let compiled = compileElasticYARARules()
        return Self.matchCompiledYARA(compiled, in: data)
    }

    // MARK: - Live User-Triggered Signature Update (Elastic YARA + Optional MalwareBazaar Feed)

    func updateThreatDatabases(config: ThreatIntelConfig) async -> ThreatDBUpdateSummary {
        var downloadedFiles = 0
        var parsedRules: [ParsedYARARule] = []
        var errNotes: [String] = []

        // 1. Fetch Elastic protections-artifacts macOS YARA rules (100% free, zero API key needed)
        do {
            let (files, rules) = try await fetchElasticMacOSYARA()
            downloadedFiles = files
            parsedRules = rules
            if !rules.isEmpty {
                let now = Date()
                self.elasticRules = rules
                self.elasticFileCount = files
                self.elasticUpdatedAt = now
                var hmap: [String: String] = [:]
                for r in rules {
                    if let h = r.referenceSampleHash?.lowercased(), h.count == 64 {
                        hmap[h] = r.threatName
                    }
                }
                self.elasticHashes = hmap

                let stored = StoredElasticDB(updatedAt: now, fileCount: files, rules: rules)
                if let data = try? JSONEncoder().encode(stored) {
                    try? data.write(to: storeDir.appendingPathComponent("elastic-yara.json"), options: .atomic)
                }
            }
        } catch {
            errNotes.append("Elastic YARA: \(error.localizedDescription)")
        }

        // 2. Fetch abuse.ch MalwareBazaar macOS & Mach-O SHA-256 hashes (when user provides free Auth-Key)
        var bazaarAdded = 0
        var bazaarNote: String? = nil
        let authKey = config.malwareBazaarAuthKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !authKey.isEmpty {
            do {
                let fetched = try await fetchMalwareBazaarMacOSHashes(authKey: authKey)
                bazaarAdded = fetched.count
                if !fetched.isEmpty {
                    let now = Date()
                    for (k, v) in fetched {
                        self.bazaarHashes[k] = v
                    }
                    self.bazaarUpdatedAt = now
                    let stored = StoredBazaarDB(updatedAt: now, hashes: self.bazaarHashes)
                    if let data = try? JSONEncoder().encode(stored) {
                        try? data.write(to: storeDir.appendingPathComponent("malwarebazaar-hashes.json"), options: .atomic)
                    }
                }
            } catch {
                bazaarNote = "MalwareBazaar: \(error.localizedDescription)"
            }
        } else {
            bazaarNote = L10n.t("risk.intel.bazaarKeyHint")
        }

        return ThreatDBUpdateSummary(
            status: currentStatus(),
            elasticDownloadedFiles: downloadedFiles,
            elasticParsedRules: parsedRules.count,
            bazaarAddedHashes: bazaarAdded,
            bazaarNote: bazaarNote,
            errorNote: errNotes.isEmpty ? nil : errNotes.joined(separator: " ; ")
        )
    }

    private func fetchElasticMacOSYARA() async throws -> (fileCount: Int, rules: [ParsedYARARule]) {
        guard let treeURL = URL(string: "https://api.github.com/repos/elastic/protections-artifacts/git/trees/main?recursive=1") else {
            throw NSError(domain: "PopMac.ThreatIntel", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid GitHub tree URL"])
        }
        var req = URLRequest(url: treeURL)
        req.timeoutInterval = 20
        req.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tree = json["tree"] as? [[String: Any]] else {
            throw NSError(domain: "PopMac.ThreatIntel", code: 502, userInfo: [NSLocalizedDescriptionKey: "Failed to list Elastic YARA rules from GitHub"])
        }

        let yarPaths = tree.compactMap { item -> String? in
            guard let p = item["path"] as? String,
                  p.hasPrefix("yara/rules/"),
                  p.hasSuffix(".yar") else { return nil }
            let low = p.lowercased()
            return (low.contains("macos") || low.contains("osx")) ? p : nil
        }

        // Download all macOS .yar files concurrently (capped at 8 workers)
        return await withTaskGroup(of: (Bool, [ParsedYARARule]).self, returning: (Int, [ParsedYARARule]).self) { group in
            var nextIdx = 0
            let maxConcurrency = 8

            func enqueue() {
                guard nextIdx < yarPaths.count else { return }
                let relPath = yarPaths[nextIdx]
                nextIdx += 1
                group.addTask {
                    guard let url = URL(string: "https://raw.githubusercontent.com/elastic/protections-artifacts/main/\(relPath)") else {
                        return (false, [])
                    }
                    var r = URLRequest(url: url)
                    r.timeoutInterval = 15
                    r.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")
                    do {
                        let (d, res) = try await URLSession.shared.data(for: r)
                        guard let h = res as? HTTPURLResponse, (200...299).contains(h.statusCode),
                              let text = String(data: d, encoding: .utf8) else {
                            return (false, [])
                        }
                        return (true, Self.parseElasticYARAContent(text))
                    } catch {
                        return (false, [])
                    }
                }
            }

            for _ in 0..<min(maxConcurrency, yarPaths.count) { enqueue() }

            var okFiles = 0
            var allRules: [ParsedYARARule] = []
            while let (ok, rules) = await group.next() {
                if ok {
                    okFiles += 1
                    allRules.append(contentsOf: rules)
                }
                enqueue()
            }
            return (okFiles, allRules)
        }
    }

    private func fetchMalwareBazaarMacOSHashes(authKey: String) async throws -> [String: String] {
        guard let url = URL(string: "https://mb-api.abuse.ch/api/v1/") else { return [:] }
        var merged: [String: String] = [:]

        let queries = [
            "query=get_taginfo&tag=macOS&limit=500",
            "query=get_file_type&file_type=macho&limit=500"
        ]

        for bodyStr in queries {
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 20
            req.setValue(authKey, forHTTPHeaderField: "Auth-Key")
            req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            req.httpBody = bodyStr.data(using: .utf8)

            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else { continue }
            if http.statusCode == 401 || http.statusCode == 403 {
                throw NSError(domain: "PopMac.MalwareBazaar", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Invalid MalwareBazaar Auth-Key (HTTP \(http.statusCode))"])
            }
            guard (200...299).contains(http.statusCode),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let rows = json["data"] as? [[String: Any]] else {
                continue
            }
            for row in rows {
                if let sha = (row["sha256_hash"] as? String)?.lowercased(), sha.count == 64 {
                    let sig = (row["signature"] as? String) ?? (row["file_type"] as? String) ?? "macOS Malware"
                    merged[sha] = sig
                }
            }
        }
        return merged
    }

    // MARK: - Single File SHA-256 Threat Intelligence Lookup (Hash-Only, Never Uploads File)

    func inspectPathHashIntel(path: String, config: ThreatIntelConfig) async -> Result<HashLookupResult, Error> {
        let resolved = Self.resolveExecutablePath(from: path)
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: resolved, isDirectory: &isDir), !isDir.boolValue else {
            return .failure(NSError(
                domain: "PopMac.HashIntel",
                code: 404,
                userInfo: [NSLocalizedDescriptionKey: L10n.fmt("risk.intel.fileMissing", resolved)]
            ))
        }

        let fileSize = ((try? fm.attributesOfItem(atPath: resolved)[.size] as? NSNumber)?.int64Value) ?? 0
        guard let sha256 = Self.computeSHA256(path: resolved) else {
            return .failure(NSError(
                domain: "PopMac.HashIntel",
                code: 500,
                userInfo: [NSLocalizedDescriptionKey: "Failed to hash file: \(resolved)"]
            ))
        }

        let builtinHit = Self.matchBuiltinIOC(text: "\(path) \(resolved)")?.family
        let localHashHit = matchLocalHash(sha256)
        let yaraHits = scanFileWithElasticYARA(path: resolved)

        // Live hash-only queries (never upload file bytes!)
        async let mbRes = queryMalwareBazaarHash(sha256: sha256, authKey: config.malwareBazaarAuthKey)
        async let vtRes = queryVirusTotalHash(sha256: sha256, apiKey: config.virusTotalAPIKey)

        let mb = await mbRes
        let vt = await vtRes

        return .success(HashLookupResult(
            originalPath: path,
            resolvedBinaryPath: resolved,
            fileSize: fileSize,
            sha256: sha256,
            builtinIOCMatch: builtinHit,
            localHashMatch: localHashHit,
            elasticYARAMatches: yaraHits,
            malwareBazaarSummary: mb.summary,
            malwareBazaarHit: mb.hit,
            virusTotalSummary: vt.summary,
            virusTotalHit: vt.hit
        ))
    }

    private func queryMalwareBazaarHash(sha256: String, authKey: String) async -> (summary: String, hit: Bool) {
        let key = authKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            return (L10n.t("risk.intel.notConfigured"), false)
        }
        guard let url = URL(string: "https://mb-api.abuse.ch/api/v1/") else {
            return ("Invalid URL", false)
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 12
        req.setValue(key, forHTTPHeaderField: "Auth-Key")
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = "query=get_info&hash=\(sha256)".data(using: .utf8)

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return ("HTTP Error", false)
            }
            let status = (json["query_status"] as? String) ?? ""
            if status == "ok", let rows = json["data"] as? [[String: Any]], let first = rows.first {
                let sig = (first["signature"] as? String) ?? "Malware Sample"
                let tags = (first["tags"] as? [String])?.prefix(3).joined(separator: ", ") ?? ""
                return (tags.isEmpty ? sig : "\(sig) (\(tags))", true)
            }
            if status == "hash_not_found" {
                return (L10n.t("risk.intel.cleanNotFound"), false)
            }
            return (status.isEmpty ? L10n.t("risk.intel.cleanNotFound") : status, false)
        } catch {
            return (error.localizedDescription, false)
        }
    }

    private func queryVirusTotalHash(sha256: String, apiKey: String) async -> (summary: String, hit: Bool) {
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            return (L10n.t("risk.intel.notConfigured"), false)
        }
        guard let url = URL(string: "https://www.virustotal.com/api/v3/files/\(sha256)") else {
            return ("Invalid URL", false)
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 12
        req.setValue(key, forHTTPHeaderField: "x-apikey")

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else { return ("Network error", false) }
            if http.statusCode == 404 {
                return (L10n.t("risk.intel.cleanNotFound"), false)
            }
            guard (200...299).contains(http.statusCode),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let dataObj = json["data"] as? [String: Any],
                  let attrs = dataObj["attributes"] as? [String: Any],
                  let stats = attrs["last_analysis_stats"] as? [String: Any] else {
                return ("HTTP \(http.statusCode)", false)
            }
            let mal = (stats["malicious"] as? Int) ?? 0
            let susp = (stats["suspicious"] as? Int) ?? 0
            let harmless = (stats["harmless"] as? Int) ?? 0
            let undetected = (stats["undetected"] as? Int) ?? 0
            let total = max(1, mal + susp + harmless + undetected)
            if mal > 0 || susp > 0 {
                return ("\(mal) malicious / \(susp) suspicious (\(total) engines)", true)
            }
            return ("0 / \(total) (\(L10n.t("risk.intel.clean")))", false)
        } catch {
            return (error.localizedDescription, false)
        }
    }

    // MARK: - Native Swift Elastic YARA Rule Parser & Utilities

    nonisolated static func parseElasticYARAContent(_ text: String) -> [ParsedYARARule] {
        var rules: [ParsedYARARule] = []
        let lines = text.components(separatedBy: .newlines)

        var curName: String? = nil
        var curThreat = ""
        var curRefHash: String? = nil
        var curHexNeedles: [String] = []
        var curAsciiNeedles: [String] = []
        var curRequireAll = true
        var section = ""

        func flush() {
            guard let name = curName else { return }
            if curRefHash != nil || !curHexNeedles.isEmpty || !curAsciiNeedles.isEmpty {
                rules.append(ParsedYARARule(
                    name: name,
                    threatName: curThreat.isEmpty ? name : curThreat,
                    referenceSampleHash: curRefHash,
                    hexNeedles: curHexNeedles,
                    asciiNeedles: curAsciiNeedles,
                    requireAll: curRequireAll
                ))
            }
            curName = nil
            curThreat = ""
            curRefHash = nil
            curHexNeedles = []
            curAsciiNeedles = []
            curRequireAll = true
            section = ""
        }

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("//") { continue }

            if line.hasPrefix("rule ") {
                flush()
                let rest = line.dropFirst(5)
                let name = rest.split(whereSeparator: { $0 == " " || $0 == "{" || $0 == ":" }).first.map(String.init) ?? ""
                if !name.isEmpty { curName = name }
                continue
            }
            guard curName != nil else { continue }

            if line == "}" {
                flush()
                continue
            }
            if line == "meta:" { section = "meta"; continue }
            if line == "strings:" { section = "strings"; continue }
            if line == "condition:" { section = "condition"; continue }

            switch section {
            case "meta":
                if line.hasPrefix("threat_name"), let v = extractQuotedValue(line) {
                    curThreat = v
                } else if line.hasPrefix("reference_sample"), let v = extractQuotedValue(line), v.count == 64 {
                    curRefHash = v.lowercased()
                }
            case "strings":
                if let eqIdx = line.firstIndex(of: "=") {
                    let rhs = line[line.index(after: eqIdx)...].trimmingCharacters(in: .whitespaces)
                    if rhs.hasPrefix("{"), let close = rhs.firstIndex(of: "}") {
                        let inner = String(rhs[rhs.index(after: rhs.startIndex)..<close])
                        // Pick longest contiguous concrete hex chunk (no wildcards ??)
                        let best = longestConcreteHexChunk(inner)
                        if best.count >= 16 { // >= 8 bytes avoids false positives
                            curHexNeedles.append(best)
                        }
                    } else if rhs.hasPrefix("\""), let literal = extractQuotedValue(String(rhs)), literal.count >= 6 {
                        curAsciiNeedles.append(literal)
                    }
                }
            case "condition":
                let low = line.lowercased()
                // Only treat as loose "any" when there is NO compound "and" clause combining multiple groups
                if (low.contains("any of them") || low.contains("1 of them")) && !low.contains(" and ") {
                    curRequireAll = false
                } else if low.contains("all of") || low.contains(" and ") {
                    curRequireAll = true
                }
            default:
                break
            }
        }
        flush()
        return rules
    }

    private nonisolated static func extractQuotedValue(_ line: String) -> String? {
        guard let first = line.firstIndex(of: "\"") else { return nil }
        var out = ""
        var escaped = false
        var idx = line.index(after: first)
        while idx < line.endIndex {
            let ch = line[idx]
            if escaped {
                switch ch {
                case "n": out.append("\n")
                case "r": out.append("\r")
                case "t": out.append("\t")
                case "\\": out.append("\\")
                case "\"": out.append("\"")
                default: out.append(ch)
                }
                escaped = false
            } else if ch == "\\" {
                escaped = true
            } else if ch == "\"" {
                return out
            } else {
                out.append(ch)
            }
            idx = line.index(after: idx)
        }
        return nil
    }

    private nonisolated static func longestConcreteHexChunk(_ raw: String) -> String {
        let tokens = raw.split(whereSeparator: { $0.isWhitespace })
        var best = ""
        var cur = ""
        for tok in tokens {
            let s = String(tok)
            if s.count == 2, s.allSatisfy({ $0.isHexDigit }) {
                cur.append(s)
            } else {
                if cur.count > best.count { best = cur }
                cur = ""
            }
        }
        if cur.count > best.count { best = cur }
        return best
    }

    nonisolated static func hexStringToData(_ hex: String) -> Data? {
        guard hex.count % 2 == 0, !hex.isEmpty else { return nil }
        var data = Data(capacity: hex.count / 2)
        var idx = hex.startIndex
        while idx < hex.endIndex {
            let next = hex.index(idx, offsetBy: 2)
            guard let byte = UInt8(hex[idx..<next], radix: 16) else { return nil }
            data.append(byte)
            idx = next
        }
        return data
    }

    /// If path is a LaunchAgent/LaunchDaemon .plist, resolve its target executable path automatically.
    nonisolated static func resolveExecutablePath(from path: String) -> String {
        let expanded = (path as NSString).expandingTildeInPath
        if expanded.hasSuffix(".plist"),
           let data = try? Data(contentsOf: URL(fileURLWithPath: expanded)),
           let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] {
            if let prog = plist["Program"] as? String, !prog.isEmpty, FileManager.default.fileExists(atPath: prog) {
                return prog
            }
            if let args = plist["ProgramArguments"] as? [String], let first = args.first, !first.isEmpty, FileManager.default.fileExists(atPath: first) {
                return first
            }
        }
        if expanded.hasSuffix(".app"), let bundle = Bundle(path: expanded), let exec = bundle.executablePath {
            return exec
        }
        return expanded
    }

    nonisolated static func computeSHA256(path: String) -> String? {
        guard let handle = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let chunk = handle.readData(ofLength: 256 * 1024)
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        let digest = hasher.finalize()
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Deep Malware Scan Engine (Single-Pass SHA-256 + Pre-Compiled Elastic YARA + Built-in IOC)

    func injectRulesForTesting(_ rules: [ParsedYARARule], hashes: [String: String] = [:]) {
        self.elasticRules = rules
        for (k, v) in hashes {
            self.bazaarHashes[k.lowercased()] = v
        }
    }

    private struct CompiledYARARule: Sendable {
        let label: String
        let hexNeedles: [Data]
        let asciiNeedles: [Data]
        let minMatchesRequired: Int
    }

    /// Common benign macOS tool/protocol tokens that must NEVER trigger an alert alone
    /// when a compound Elastic YARA condition was simplified to non-all matching.
    private nonisolated static let genericBenignTokens: Set<String> = [
        "osascript", "applescript", "embed://", "launchctl", "/bin/sh", "/bin/bash", "/bin/zsh"
    ]

    private func compileElasticYARARules() -> [CompiledYARARule] {
        elasticRules.compactMap { rule in
            let hex = rule.hexNeedles.compactMap { Self.hexStringToData($0) }
            let filteredAsciiStrings = rule.requireAll
                ? rule.asciiNeedles
                : rule.asciiNeedles.filter { !Self.genericBenignTokens.contains($0.lowercased()) }
            let ascii = filteredAsciiStrings.compactMap { $0.data(using: .utf8) }
            let total = hex.count + ascii.count
            guard total > 0 else { return nil }

            // Hardened match threshold:
            // - Strict rules require all extracted needles.
            // - Loose ("any of") rules with multiple needles require at least 2 distinct hits
            //   (prevents single-string false positives on legitimate developer apps like Docker/Sequel Ace).
            let minRequired: Int
            if rule.requireAll {
                minRequired = total
            } else if total >= 2 {
                minRequired = 2
            } else {
                // Single-needle loose rule: only allow if it's a concrete binary hex signature (>= 10 bytes)
                // or a highly specific long ASCII indicator (>= 16 chars)
                let hasStrongHex = hex.first.map { $0.count >= 10 } ?? false
                let hasStrongAscii = ascii.first.map { $0.count >= 16 } ?? false
                guard hasStrongHex || hasStrongAscii else { return nil }
                minRequired = 1
            }

            let label = rule.threatName.isEmpty ? rule.name : rule.threatName
            return CompiledYARARule(
                label: label,
                hexNeedles: hex,
                asciiNeedles: ascii,
                minMatchesRequired: minRequired
            )
        }
    }

    /// Collects deduplicated scan targets across all 4 scopes:
    /// 1) Active non-system processes, 2) All startup items, 3) /Applications & ~/Applications main binaries,
    /// 4) ~/Downloads executables, scripts, installers & app bundles.
    nonisolated static func collectDeepScanTargets(
        processes: [ProcessItem],
        startupItems: [StartupItem],
        applicationsDirs: [String]? = nil,
        downloadsDir: String? = nil
    ) -> (targets: [DeepMalwareScanTarget], procCount: Int, startupCount: Int, appsCount: Int, downloadsCount: Int) {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        let selfExec = Bundle.main.executablePath.map { URL(fileURLWithPath: $0).resolvingSymlinksInPath().path }

        var seenPaths = Set<String>()
        var targets: [DeepMalwareScanTarget] = []
        var procCount = 0
        var startupCount = 0
        var appsCount = 0
        var downloadsCount = 0

        func addTarget(rawPath: String, displayName: String, scope: DeepMalwareScanScope, pid: Int32? = nil) {
            let resolved = resolveExecutablePath(from: rawPath)
            guard !resolved.isEmpty else { return }
            let canonical = URL(fileURLWithPath: resolved).resolvingSymlinksInPath().path
            // Skip Apple SIP-protected OS system binaries & PopMac's own executable (which contains IOC indicator literals)
            if canonical.hasPrefix("/System/") || canonical.hasPrefix("/usr/libexec/") || canonical.hasPrefix("/sbin/") {
                return
            }
            if let selfExec, canonical == selfExec {
                return
            }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: canonical, isDirectory: &isDir), !isDir.boolValue else { return }
            guard seenPaths.insert(canonical).inserted else { return }
            targets.append(DeepMalwareScanTarget(path: canonical, displayName: displayName, scope: scope, pid: pid))
            switch scope {
            case .processes: procCount += 1
            case .startup: startupCount += 1
            case .applications: appsCount += 1
            case .downloads: downloadsCount += 1
            }
        }

        // 1. All active third-party processes
        for proc in processes where !proc.executablePath.isEmpty {
            addTarget(rawPath: proc.executablePath, displayName: proc.name, scope: .processes, pid: proc.pid)
        }

        // 2. All startup items (LaunchAgents & LaunchDaemons)
        for item in startupItems {
            let candidate = item.programPath.isEmpty ? item.plistPath : item.programPath
            addTarget(rawPath: candidate, displayName: item.displayName, scope: .startup)
        }

        // 3. /Applications, /Applications/Utilities & ~/Applications main executables (+ embedded LoginItems)
        let appDirs = applicationsDirs ?? ["/Applications", "/Applications/Utilities", "\(home)/Applications"]
        for dir in appDirs {
            guard let items = try? fm.contentsOfDirectory(atPath: dir) else { continue }
            for entry in items where entry.hasSuffix(".app") {
                let appURL = URL(fileURLWithPath: dir).appendingPathComponent(entry)
                let appName = String(entry.dropLast(4))
                if let bundle = Bundle(url: appURL), let exec = bundle.executablePath {
                    addTarget(rawPath: exec, displayName: appName, scope: .applications)
                }
                let loginItemsDir = appURL.appendingPathComponent("Contents/Library/LoginItems")
                if let loginItems = try? fm.contentsOfDirectory(atPath: loginItemsDir.path) {
                    for li in loginItems where li.hasSuffix(".app") {
                        let liURL = loginItemsDir.appendingPathComponent(li)
                        if let liBundle = Bundle(url: liURL), let liExec = liBundle.executablePath {
                            addTarget(rawPath: liExec, displayName: "\(appName) · \(String(li.dropLast(4)))", scope: .applications)
                        }
                    }
                }
            }
        }

        // 4. ~/Downloads executables, scripts, installers & downloaded .app bundles
        let dlRoot = downloadsDir ?? "\(home)/Downloads"
        let scannableScriptExts: Set<String> = [
            "sh", "zsh", "bash", "command", "py", "rb", "pl", "applescript", "scpt",
            "osascript", "pkg", "mpkg", "dylib", "so", "jar", "js", "mjs", "tool"
        ]
        if let enumerator = fm.enumerator(
            at: URL(fileURLWithPath: dlRoot),
            includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey, .isExecutableKey, .fileSizeKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) {
            var inspected = 0
            let rootDepth = URL(fileURLWithPath: dlRoot).pathComponents.count
            while let url = enumerator.nextObject() as? URL {
                inspected += 1
                if inspected > 1500 { break }
                let relDepth = url.pathComponents.count - rootDepth
                if relDepth > 4 {
                    enumerator.skipDescendants()
                    continue
                }
                let name = url.lastPathComponent
                if name == "node_modules" || name == ".git" || name == "DerivedData" {
                    enumerator.skipDescendants()
                    continue
                }
                if name.hasSuffix(".app") {
                    if let bundle = Bundle(url: url), let exec = bundle.executablePath {
                        addTarget(rawPath: exec, displayName: String(name.dropLast(4)), scope: .downloads)
                    }
                    continue
                }
                let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isExecutableKey, .fileSizeKey])
                guard values?.isRegularFile == true else { continue }
                let fileSize = values?.fileSize ?? 0
                guard fileSize > 0, fileSize <= 200 * 1024 * 1024 else { continue }

                let ext = url.pathExtension.lowercased()
                if scannableScriptExts.contains(ext) {
                    addTarget(rawPath: url.path, displayName: name, scope: .downloads)
                } else if values?.isExecutable == true || Self.hasMachOOrShebangHeader(path: url.path) {
                    addTarget(rawPath: url.path, displayName: name, scope: .downloads)
                }
            }
        }

        return (targets, procCount, startupCount, appsCount, downloadsCount)
    }

    private nonisolated static func hasMachOOrShebangHeader(path: String) -> Bool {
        guard let handle = FileHandle(forReadingAtPath: path) else { return false }
        defer { try? handle.close() }
        let header = handle.readData(ofLength: 4)
        guard header.count >= 2 else { return false }
        if header[0] == 0x23 && header[1] == 0x21 { return true }
        guard header.count == 4 else { return false }
        let b0 = header[0], b1 = header[1], b2 = header[2], b3 = header[3]
        let isMachO64LE = (b0 == 0xCF && b1 == 0xFA && b2 == 0xED && b3 == 0xFE)
        let isMachO64BE = (b0 == 0xFE && b1 == 0xED && b2 == 0xFA && b3 == 0xCF)
        let isMachO32LE = (b0 == 0xCE && b1 == 0xFA && b2 == 0xED && b3 == 0xFE)
        let isFatBinary = (b0 == 0xCA && b1 == 0xFE && b2 == 0xBA && b3 == 0xBE)
        return isMachO64LE || isMachO64BE || isMachO32LE || isFatBinary
    }

    private nonisolated static func matchCompiledYARA(_ rules: [CompiledYARARule], in data: Data) -> [String] {
        guard !rules.isEmpty, !data.isEmpty else { return [] }
        var matched: [String] = []
        var seen = Set<String>()
        for rule in rules {
            let totalNeedles = rule.hexNeedles.count + rule.asciiNeedles.count
            let needed = rule.minMatchesRequired
            var remaining = totalNeedles
            var matchedCount = 0

            for needle in rule.hexNeedles {
                if data.range(of: needle) != nil {
                    matchedCount += 1
                    if matchedCount >= needed { break }
                }
                remaining -= 1
                if matchedCount + remaining < needed { break }
            }

            if matchedCount < needed && matchedCount + remaining >= needed {
                for needle in rule.asciiNeedles {
                    if data.range(of: needle) != nil {
                        matchedCount += 1
                        if matchedCount >= needed { break }
                    }
                    remaining -= 1
                    if matchedCount + remaining < needed { break }
                }
            }

            if matchedCount >= needed && seen.insert(rule.label).inserted {
                matched.append(rule.label)
                if matched.count >= 3 { break }
            }
        }
        return matched
    }

    /// Reads the target file once to compute SHA-256 and evaluate pre-compiled Elastic YARA rules.
    private nonisolated static func scanSingleFile(
        path: String,
        compiledRules: [CompiledYARARule]
    ) -> (sha256: String?, yaraHits: [String]) {
        let fm = FileManager.default
        guard let attrs = try? fm.attributesOfItem(atPath: path),
              let size = (attrs[.size] as? NSNumber)?.int64Value,
              size > 0 else {
            return (nil, [])
        }

        // Fast single-read path for files <= 25 MB
        if size <= 25 * 1024 * 1024,
           let mapped = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe) {
            let digest = SHA256.hash(data: mapped)
            let sha = digest.map { String(format: "%02x", $0) }.joined()
            let hits = matchCompiledYARA(compiledRules, in: mapped)
            return (sha, hits)
        }

        // Streaming SHA-256 + head(4MB)/tail(1MB) YARA scan for huge binaries (>25 MB)
        guard let handle = FileHandle(forReadingAtPath: path) else { return (nil, []) }
        defer { try? handle.close() }
        var hasher = SHA256()
        var headSample = Data()
        let maxHead = 4 * 1024 * 1024
        var tailSample = Data()
        let maxTail = 1 * 1024 * 1024

        while true {
            let chunk = handle.readData(ofLength: 256 * 1024)
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
            if headSample.count < maxHead {
                let needed = min(chunk.count, maxHead - headSample.count)
                headSample.append(chunk.prefix(needed))
            }
            if chunk.count >= maxTail {
                tailSample = Data(chunk.suffix(maxTail))
            } else {
                tailSample.append(chunk)
                if tailSample.count > maxTail {
                    tailSample.removeFirst(tailSample.count - maxTail)
                }
            }
        }

        let sha = hasher.finalize().map { String(format: "%02x", $0) }.joined()
        var yaraHits = matchCompiledYARA(compiledRules, in: headSample)
        if yaraHits.isEmpty && !tailSample.isEmpty {
            yaraHits = matchCompiledYARA(compiledRules, in: tailSample)
        }
        return (sha, yaraHits)
    }

    /// Executes a cancellable Deep Malware Scan across active processes, startup items,
    /// /Applications main executables, and ~/Downloads executables & scripts.
    func runDeepMalwareScan(
        processes: [ProcessItem],
        startupItems: [StartupItem],
        applicationsDirs: [String]? = nil,
        downloadsDir: String? = nil,
        onProgress: @Sendable @escaping (DeepMalwareScanProgress) -> Void
    ) async -> DeepMalwareScanResult {
        let startTime = Date()
        let compiledRules = compileElasticYARARules()
        let localBazaar = bazaarHashes
        let localElasticHashes = elasticHashes
        let hashDBCount = localBazaar.count + localElasticHashes.count

        let collected = Self.collectDeepScanTargets(
            processes: processes,
            startupItems: startupItems,
            applicationsDirs: applicationsDirs,
            downloadsDir: downloadsDir
        )
        let targets = collected.targets
        let total = targets.count

        onProgress(DeepMalwareScanProgress(
            phaseLabel: L10n.t("risk.deep.scanningPhase"),
            scannedFiles: 0,
            totalFiles: total,
            currentScope: targets.first?.scope,
            currentPath: targets.first?.path ?? "",
            hitsCount: 0,
            procCount: collected.procCount,
            startupCount: collected.startupCount,
            appsCount: collected.appsCount,
            downloadsCount: collected.downloadsCount,
            elapsedSeconds: 0
        ))

        var hits: [DeepMalwareScanHit] = []
        var scanned = 0
        var lastEmit = Date.distantPast
        var cancelled = false

        for target in targets {
            if Task.isCancelled {
                cancelled = true
                break
            }

            let now = Date()
            if now.timeIntervalSince(lastEmit) >= 0.05 || scanned == 0 {
                lastEmit = now
                onProgress(DeepMalwareScanProgress(
                    phaseLabel: L10n.t("risk.deep.scanningPhase"),
                    scannedFiles: scanned,
                    totalFiles: total,
                    currentScope: target.scope,
                    currentPath: target.path,
                    hitsCount: hits.count,
                    procCount: collected.procCount,
                    startupCount: collected.startupCount,
                    appsCount: collected.appsCount,
                    downloadsCount: collected.downloadsCount,
                    elapsedSeconds: now.timeIntervalSince(startTime)
                ))
            }

            var matchedEngine: String? = nil
            var matchedThreat: String? = nil
            var matchedDetail: String = target.path

            if let fam = Self.matchBuiltinIOC(text: "\(target.displayName) \(target.path)") {
                matchedEngine = "Built-in IOC"
                matchedThreat = fam.family
                matchedDetail = "\(fam.description) · \(target.path)"
            }

            let fileRes = Self.scanSingleFile(path: target.path, compiledRules: compiledRules)
            let sha = fileRes.sha256 ?? ""

            if matchedEngine == nil, !sha.isEmpty {
                if let fam = localBazaar[sha] {
                    matchedEngine = "MalwareBazaar SHA-256"
                    matchedThreat = fam
                    matchedDetail = "SHA-256: \(sha) · \(target.path)"
                } else if let fam = localElasticHashes[sha] {
                    matchedEngine = "Elastic Hash DB"
                    matchedThreat = fam
                    matchedDetail = "SHA-256: \(sha) · \(target.path)"
                }
            }

            if matchedEngine == nil, let firstYara = fileRes.yaraHits.first {
                matchedEngine = "Elastic YARA"
                matchedThreat = firstYara
                let extra = fileRes.yaraHits.count > 1 ? " (+\(fileRes.yaraHits.count - 1))" : ""
                matchedDetail = "Rule: \(firstYara)\(extra) · \(target.path)"
            }

            if let eng = matchedEngine, let threat = matchedThreat {
                hits.append(DeepMalwareScanHit(
                    id: "\(target.scope.rawValue):\(target.path)",
                    scope: target.scope,
                    displayName: target.displayName,
                    path: target.path,
                    sha256: sha,
                    engine: eng,
                    threatName: threat,
                    detail: matchedDetail,
                    pid: target.pid
                ))
            }

            scanned += 1
            if scanned % 4 == 0 {
                await Task.yield()
            }
        }

        let elapsed = Date().timeIntervalSince(startTime)
        onProgress(DeepMalwareScanProgress(
            phaseLabel: cancelled ? L10n.t("risk.deep.cancelledTitle") : L10n.t("risk.deep.doneTitle"),
            scannedFiles: scanned,
            totalFiles: total,
            currentScope: nil,
            currentPath: "",
            hitsCount: hits.count,
            procCount: collected.procCount,
            startupCount: collected.startupCount,
            appsCount: collected.appsCount,
            downloadsCount: collected.downloadsCount,
            elapsedSeconds: elapsed
        ))

        return DeepMalwareScanResult(
            scannedFiles: scanned,
            totalFiles: total,
            procCount: collected.procCount,
            startupCount: collected.startupCount,
            appsCount: collected.appsCount,
            downloadsCount: collected.downloadsCount,
            yaraRuleCount: compiledRules.count,
            hashDBCount: hashDBCount,
            elapsedSeconds: elapsed,
            wasCancelled: cancelled,
            completedAt: Date(),
            hits: hits
        )
    }
}
