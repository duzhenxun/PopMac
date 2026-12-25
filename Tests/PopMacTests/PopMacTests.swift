import CoreGraphics
import ImageIO
import XCTest
@testable import PopMac

final class PopMacTests: XCTestCase {
    func testPathSafetyGuardBlocksCriticalPaths() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("/"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("/System/Library"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("/usr/bin/ls"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash(home))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("\(home)/Documents"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("\(home)/Library/Caches"))

        // Cloud FileProvider & critical Apple system caches must always be blocked
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("\(home)/Library/Caches/CloudKit"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("\(home)/Library/Caches/com.apple.bird"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("\(home)/Library/Caches/com.apple.Spotlight"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("\(home)/Library/Mobile Documents/com~apple~CloudDocs/a.txt"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash("\(home)/Library/CloudStorage/Dropbox"))

        XCTAssertTrue(PathSafetyGuard.isSafeToTrash("\(home)/Library/Caches/com.example.demo"))
        XCTAssertFalse(PathSafetyGuard.isSafeToTrash(
            "\(home)/Library/Caches/com.example.demo/sub",
            exclusions: ["\(home)/Library/Caches/com.example.demo"]
        ))
    }

    func testProtectedProcessesCannotBeKilled() {
        XCTAssertTrue(PathSafetyGuard.isProtectedProcess(pid: 1, name: "launchd", path: "/sbin/launchd"))
        XCTAssertTrue(PathSafetyGuard.isProtectedProcess(pid: 120, name: "WindowServer", path: "/System/Library/PrivateFrameworks/SkyLight.framework/Resources/WindowServer"))
        XCTAssertFalse(PathSafetyGuard.isProtectedProcess(pid: 45678, name: "node", path: "/opt/homebrew/bin/node"))
    }

    func testPortParserHandlesListenAndEstablished() {
        let sample = """
        COMMAND   PID USER   FD   TYPE             DEVICE SIZE/OFF NODE NAME
        node    12345 dds    22u  IPv4 0x1234567890abcdef      0t0  TCP *:3000 (LISTEN)
        redis   23456 dds    10u  IPv4 0xabcdef1234567890      0t0  TCP 127.0.0.1:6379 (LISTEN)
        Chrome  34567 dds    45u  IPv4 0x1111222233334444      0t0  TCP 192.168.1.5:55123->142.250.1.1:443 (ESTABLISHED)
        """
        let entries = PortScannerService.parseLsofOutput(sample)
        XCTAssertEqual(entries.count, 3)

        let nodeEntry = entries.first { $0.port == 3000 }
        XCTAssertEqual(nodeEntry?.devTag, "Node / Next")
        XCTAssertEqual(nodeEntry?.isExposedAllInterfaces, true)
        XCTAssertEqual(nodeEntry?.isListening, true)
    }

    func testNetstatParserAndMergeHandlesRootDaemonsAndSpacedNames() {
        let tcpSample = """
        Active Internet connections (including servers)
        Proto Recv-Q Send-Q  Local Address          Foreign Address        (state)          rxbytes      txbytes  rhiwat  shiwat          process:pid    state
        tcp4       0      0  127.0.0.1.58680        *.*                    LISTEN                 0            0  131072  131072 Trae CN Helper (:30422  00100
        tcp4       0      0  *.88                   *.*                    LISTEN                 0            0  131072  131072              kdc:62120  00180
        tcp6       0      0  ::1.19825              *.*                    LISTEN                 0            0  131072  131072             node:43876  00100
        tcp4       0      0  127.0.0.1.20241        *.*                    LISTEN                 0            0  131072  131072      cloudflared:1667   00180
        """
        let udpSample = """
        Active Internet connections (including servers)
        Proto Recv-Q Send-Q  Local Address          Foreign Address        (state)          rxbytes      txbytes  rhiwat  shiwat          process:pid    state
        udp4       0      0  *.61227                *.*                                           0           30  786896    9216         RustDesk:76867  00100
        udp4       0      0  *.*                    *.*                                           0            0  786896    9216      eapolclient:80085  00000
        """

        let parsed = PortScannerService.parseNetstatOutput(tcpOutput: tcpSample, udpOutput: udpSample)
        XCTAssertEqual(parsed.count, 5)

        let kdc = parsed.first { $0.port == 88 }
        XCTAssertEqual(kdc?.pid, 62120)
        XCTAssertEqual(kdc?.processName, "kdc")
        XCTAssertEqual(kdc?.isExposedAllInterfaces, true)
        XCTAssertEqual(kdc?.isListening, true)

        let trae = parsed.first { $0.port == 58680 }
        XCTAssertEqual(trae?.pid, 30422)
        XCTAssertEqual(trae?.processName, "Trae CN Helper (")

        let v6 = parsed.first { $0.port == 19825 }
        XCTAssertEqual(v6?.localAddress, "[::1]:19825")

        let udp = parsed.first { $0.port == 61227 }
        XCTAssertEqual(udp?.proto, "UDP")
        XCTAssertEqual(udp?.pid, 76867)

        // Merging should keep lsof primary entries and append root daemons without duplicating shared ports
        let lsofPrimary = PortScannerService.parseLsofOutput("""
        COMMAND   PID USER   FD   TYPE             DEVICE SIZE/OFF NODE NAME
        node    43876 dds    15u  IPv6 0x1234567890abcdef      0t0  TCP [::1]:19825 (LISTEN)
        """)
        let merged = PortScannerService.mergePortEntries(primary: lsofPrimary, fallback: parsed)
        XCTAssertEqual(merged.filter { $0.port == 19825 && $0.pid == 43876 }.count, 1)
        XCTAssertEqual(merged.filter { $0.port == 88 && $0.pid == 62120 }.count, 1)
    }

    func testDuplicateFastAndFullHashIdentifiesExactCopies() async throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("popmac-dup-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let payload = Data(repeating: 0x5A, count: 16_384)
        let diffPayload = Data(repeating: 0x3C, count: 16_384)
        try payload.write(to: tmpDir.appendingPathComponent("a.bin"))
        try payload.write(to: tmpDir.appendingPathComponent("b.bin"))
        try diffPayload.write(to: tmpDir.appendingPathComponent("c.bin"))

        let scanner = DuplicateScannerService()
        let groups = await scanner.scan(folder: tmpDir, minSizeBytes: 1024) { _ in }
        XCTAssertEqual(groups.count, 1)
        XCTAssertEqual(groups[0].files.count, 2)
        XCTAssertEqual(groups[0].reclaimableBytes, 16_384)
    }

    func testLocalizationDefaultsToEnglishAndSwitchesAllSevenLanguages() {
        XCTAssertEqual(AppLanguage.allCases.count, 7)
        XCTAssertEqual(L10n.t("nav.cleaner", lang: .en), "Space Cleaner")
        XCTAssertEqual(L10n.t("nav.cleaner", lang: .zhHans), "空间清理")
        XCTAssertEqual(L10n.t("nav.cleaner", lang: .zhHant), "空間清理")
        XCTAssertEqual(L10n.t("nav.cleaner", lang: .ja), "ストレージ整理")
        XCTAssertEqual(L10n.t("nav.cleaner", lang: .de), "Speicherbereinigung")
        XCTAssertEqual(L10n.t("nav.cleaner", lang: .ko), "공간 정리")
        XCTAssertEqual(L10n.t("nav.cleaner", lang: .fr), "Nettoyage")

        L10n.current = .en
        XCTAssertEqual(AIAskKind.disableStartup.sheetTitle, "Ask AI: Safe to Disable / Quit?")
        L10n.current = .zhHans
        XCTAssertEqual(AIAskKind.disableStartup.sheetTitle, "AI 帮我看：能不能关？")
        L10n.current = .en
    }

    func testSystemLanguageDetection() {
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["zh-Hans-CN", "en-US"]), .zhHans)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["zh_CN"]), .zhHans)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["zh-Hant-TW", "en-US"]), .zhHant)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["zh-HK"]), .zhHant)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["ja-JP"]), .ja)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["de-DE"]), .de)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["ko-KR"]), .ko)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["fr-FR"]), .fr)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["es-ES", "ja-JP"]), .ja)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: ["es-ES", "ru-RU"]), .en)
        XCTAssertEqual(AppLanguage.detectSystemLanguage(preferredLanguages: []), .en)
    }

    func testLargeFileScannerThresholdAndCategoryClassification() async throws {
        XCTAssertEqual(LargeFileCategory.classify(extension: "mp4"), .video)
        XCTAssertEqual(LargeFileCategory.classify(extension: "dmg"), .diskImage)
        XCTAssertEqual(LargeFileCategory.classify(extension: "gguf"), .modelData)

        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("popmac-large-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        try Data(repeating: 1, count: 4096).write(to: tmpDir.appendingPathComponent("small.txt"))
        try Data(repeating: 2, count: 120_000).write(to: tmpDir.appendingPathComponent("movie.mp4"))

        let scanner = LargeFileScannerService()
        let found = await scanner.scan(folder: tmpDir, minSizeBytes: 50_000, exclusions: []) { _ in }
        XCTAssertEqual(found.count, 1)
        XCTAssertEqual(found.first?.name, "movie.mp4")
    }

    func testMarkdownParserHandlesHeadingsListsQuotesAndCode() {
        let md = """
        ## 1. FileVault
        > Note
        1. Open **Settings**
        - Check `login.sh`
        ```bash
        ls -la
        ```
        """
        let blocks = MarkdownParser.parse(md)
        XCTAssertEqual(blocks.count, 5)
    }

    func testMenuBarDisplayModesFormatProperly() {
        var snap = TelemetrySnapshot()
        snap.cpuTotalPercent = 34.6
        snap.gpuDevicePercent = 18.2
        snap.memoryUsedBytes = 8_000_000_000
        snap.memoryTotalBytes = 16_000_000_000
        snap.netDownBps = 2 * 1024 * 1024
        snap.netUpBps = 64 * 1024
        snap.cpuTemperature = 48.4

        XCTAssertNil(MenuBarMetricItem.formatMenuBarText(selected: [], telemetry: snap))
        XCTAssertEqual(MenuBarMetricItem.formatMenuBarText(selected: [.cpu], telemetry: snap), "35%")
        XCTAssertEqual(MenuBarMetricItem.formatMenuBarText(selected: [.cpu, .memory], telemetry: snap), "CPU 35% · RAM 50%")
        let multi = MenuBarMetricItem.formatMenuBarText(selected: [.gpu, .network, .temperature], telemetry: snap) ?? ""
        XCTAssertTrue(multi.contains("GPU 18%"))
        XCTAssertTrue(multi.contains("2.0 M/s"))
        XCTAssertTrue(multi.contains("48°C"))
    }

    func testAppArtifactMatcherPrecisionAndSafety() {
        let app = InstalledAppInfo(
            id: "/Applications/Figma.app",
            name: "Figma",
            bundleID: "com.figma.Desktop",
            version: "124.0",
            appURL: URL(fileURLWithPath: "/Applications/Figma.app"),
            bundleSize: 200_000_000,
            isRunning: false
        )
        let matcher = AppUninstallerService.ArtifactMatcher(app: app)
        XCTAssertTrue(matcher.matches(entryName: "com.figma.Desktop.plist"))
        XCTAssertTrue(matcher.matches(entryName: "com.figma.Desktop.savedState"))
        XCTAssertTrue(matcher.matches(entryName: "TEAM123.com.figma.Desktop"))
        XCTAssertTrue(matcher.matches(entryName: "Figma"))
        XCTAssertFalse(matcher.matches(entryName: "com.google.Chrome"))
        XCTAssertFalse(matcher.matches(entryName: "Spotlight"))
    }

    func testConfirmFormatStringsWorkSafelyAcrossAllSevenLanguages() {
        let prev = L10n.current
        defer { L10n.setLanguage(prev) }

        for lang in AppLanguage.allCases {
            L10n.setLanguage(lang)
            let portMsg = L10n.fmt("ports.confirmMsg", "Apifox", Int32(54131), 4523)
            XCTAssertTrue(portMsg.contains("Apifox"), "Missing process name in \(lang)")
            XCTAssertTrue(portMsg.contains("54131"), "Missing PID in \(lang)")
            XCTAssertTrue(portMsg.contains("4523"), "Missing port in \(lang)")

            let uninstMsg = L10n.fmt("uninst.confirmMsg", "Figma", 4, "1.2 GB")
            XCTAssertTrue(uninstMsg.contains("Figma"), "Missing app name in \(lang)")

            let killMsg = L10n.fmt("res.killMsg", "node", Int32(66825))
            XCTAssertTrue(killMsg.contains("66825"), "Missing PID in \(lang)")
        }
    }

    func testElasticYARAParserAndBuiltinMalwareIOCMatching() {
        let sampleYAR = """
        rule MacOS_Trojan_Adload_4995469f {
            meta:
                threat_name = "MacOS.Trojan.Adload"
                reference_sample = "6464ca7b36197cccf0dac00f21c43f0cb09f900006b1934e2b3667b367114de5"
            strings:
                $a = { 49 8B 77 08 49 8B 4F 20 48 BF 89 88 88 88 }
                $b = "SearchMarquisHelper" ascii
            condition:
                all of them
        }
        """
        let rules = ThreatIntelService.parseElasticYARAContent(sampleYAR)
        XCTAssertEqual(rules.count, 1)
        XCTAssertEqual(rules[0].threatName, "MacOS.Trojan.Adload")
        XCTAssertEqual(rules[0].referenceSampleHash, "6464ca7b36197cccf0dac00f21c43f0cb09f900006b1934e2b3667b367114de5")
        XCTAssertEqual(rules[0].hexNeedles.count, 1)
        XCTAssertEqual(rules[0].asciiNeedles, ["SearchMarquisHelper"])
        XCTAssertTrue(rules[0].requireAll)

        XCTAssertNotNil(ThreatIntelService.matchBuiltinIOC(text: "/Users/test/Library/LaunchAgents/com.adload.daemon.plist"))
        XCTAssertEqual(ThreatIntelService.matchBuiltinIOC(text: "xmrig --donate-level=1")?.family, "XMRig Cryptominer")
        XCTAssertNil(ThreatIntelService.matchBuiltinIOC(text: "/Applications/Google Chrome.app"))
    }

    func testDeepMalwareScanDetectsYARAHashAndDownloadsScripts() async throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("popmac-deep-scan-\(UUID().uuidString)")
        let dlDir = tmpDir.appendingPathComponent("Downloads")
        try FileManager.default.createDirectory(at: dlDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let cleanScript = dlDir.appendingPathComponent("hello.sh")
        try "#!/bin/zsh\necho hello\n".write(to: cleanScript, atomically: true, encoding: .utf8)

        let badScript = dlDir.appendingPathComponent("install_helper.sh")
        try "#!/bin/zsh\n# AtomicStealer_Unique_YARA_Marker_991\ncurl evil\n".write(to: badScript, atomically: true, encoding: .utf8)

        // Benign script mentioning normal "osascript" must NOT trigger loose EncodedOsascript false positive
        let normalAppScript = dlDir.appendingPathComponent("notify.sh")
        try "#!/bin/zsh\nosascript -e 'display notification \"done\"'\n".write(to: normalAppScript, atomically: true, encoding: .utf8)

        let service = ThreatIntelService()
        await service.injectRulesForTesting([
            ParsedYARARule(
                name: "Test_MacOS_Stealer",
                threatName: "MacOS.Trojan.TestStealer",
                referenceSampleHash: nil,
                hexNeedles: [],
                asciiNeedles: ["AtomicStealer_Unique_YARA_Marker_991"],
                requireAll: true
            ),
            ParsedYARARule(
                name: "Macos_Infostealer_EncodedOsascript_eeb54a7e",
                threatName: "Macos.Infostealer.EncodedOsascript",
                referenceSampleHash: nil,
                hexNeedles: ["626173653634202d64207c206f7361736372697074"],
                asciiNeedles: ["osascript", "6f7361736372697074"],
                requireAll: false
            )
        ])

        let result = await service.runDeepMalwareScan(
            processes: [],
            startupItems: [],
            applicationsDirs: [],
            downloadsDir: dlDir.path,
            onProgress: { _ in }
        )

        XCTAssertFalse(result.wasCancelled)
        XCTAssertEqual(result.downloadsCount, 3)
        XCTAssertEqual(result.scannedFiles, 3)
        XCTAssertEqual(result.hits.count, 1)
        XCTAssertEqual(result.hits.first?.threatName, "MacOS.Trojan.TestStealer")
        XCTAssertEqual(result.hits.first?.engine, "Elastic YARA")
    }

    func testStartupOrphanSafetyGuardAndBareCommandResolution() {
        // Bare macOS command "open" should resolve to /usr/bin/open (Apple signed), not missingBinary
        let (openState, _) = StartupManagerService.verifyCodeSignature(binaryPath: "open")
        XCTAssertNotEqual(openState, .missingBinary)

        let appleItem = StartupItem(
            id: "1",
            label: "com.apple.spotlight",
            displayName: "spotlight",
            programPath: "/nonexistent",
            arguments: [],
            plistPath: "/System/Library/LaunchAgents/com.apple.spotlight.plist",
            domain: .systemAgent,
            isEnabled: true,
            isRunning: false,
            runAtLoad: true,
            keepAlive: false,
            codeSign: .missingBinary,
            signerAuthority: nil
        )
        XCTAssertFalse(StartupManagerService.isSafeOrphanPlist(appleItem))

        let validThirdParty = StartupItem(
            id: "2",
            label: "com.example.tool",
            displayName: "tool",
            programPath: "/Applications/Tool.app",
            arguments: [],
            plistPath: "\(FileManager.default.homeDirectoryForCurrentUser.path)/Library/LaunchAgents/com.example.tool.plist",
            domain: .userAgent,
            isEnabled: true,
            isRunning: true,
            runAtLoad: true,
            keepAlive: false,
            codeSign: .validThirdParty,
            signerAuthority: "Developer ID"
        )
        XCTAssertFalse(StartupManagerService.isSafeOrphanPlist(validThirdParty))

        let orphanToDesk = StartupItem(
            id: "3",
            label: "com.youqu.todesk.service",
            displayName: "ToDesk",
            programPath: "/Applications/ToDesk.app/Contents/MacOS/ToDesk",
            arguments: [],
            plistPath: "/Library/LaunchDaemons/com.youqu.todesk.service.plist",
            domain: .systemDaemon,
            isEnabled: true,
            isRunning: false,
            runAtLoad: true,
            keepAlive: false,
            codeSign: .missingBinary,
            signerAuthority: nil
        )
        XCTAssertTrue(StartupManagerService.isSafeOrphanPlist(orphanToDesk))
    }

    func testRiskWhitelistMatchesByIDOrPathAndRecalculatesScore() {
        let finding = RiskFinding(
            id: "startup:unsigned:brocade",
            category: "Startup",
            title: "Unsigned: login.sh",
            detail: "/Applications/Brocadesoft/login.sh",
            targetPath: "/Applications/Brocadesoft/login.sh",
            relatedPID: nil,
            severity: .medium,
            suggestion: "Review"
        )
        let entry = RiskWhitelistEntry(
            id: "path:/Applications/Brocadesoft/login.sh",
            findingID: "different-id",
            title: "Unsigned: login.sh",
            category: "Startup",
            targetPath: "/Applications/Brocadesoft/login.sh",
            note: "Company tool login script",
            addedAt: Date()
        )
        XCTAssertTrue(entry.matches(finding: finding))
        XCTAssertEqual(RiskDetectorService.computeScore(for: [finding]), 92)
        XCTAssertEqual(RiskDetectorService.computeScore(for: []), 100)
    }

    func testSecurityMarkdownReportIncludesAllSections() {
        let report = RiskScanReport(
            score: 92,
            baselines: [
                SecurityBaselineItem(id: "sip", title: "SIP", statusLabel: "Enabled", detail: "Protected", isProtected: true, icon: "lock.shield.fill")
            ],
            findings: [
                RiskFinding(id: "f1", category: "Ports", title: "Exposed Redis", detail: "6379", targetPath: nil, relatedPID: 123, severity: .high, suggestion: "Bind 127.0.0.1")
            ],
            tccEntries: [
                TCCPrivacyEntry(id: "t1", service: "kTCCServiceSystemPolicyAllFiles", serviceTitle: "Full Disk", client: "com.popmac.app", icon: "externaldrive", appName: "PopMac", appPath: "/Applications/PopMac.app", isInstalled: true, isCommandLine: false)
            ],
            dbStatus: ThreatDatabaseStatus(xprotectVersion: "5380", xprotectYARARuleCount: 600, elasticFileCount: 49, elasticRuleCount: 93),
            scannedAt: Date()
        )
        let md = RiskDetectorService.buildMarkdownSecurityReport(
            report: report,
            ports: [],
            deepScan: nil,
            whitelist: [
                RiskWhitelistEntry(id: "w1", findingID: "x", title: "login.sh", category: "Startup", targetPath: "/Applications/Brocadesoft/login.sh", note: "Office driver", addedAt: Date())
            ]
        )
        XCTAssertTrue(md.contains("# PopMac Security Audit Report"))
        XCTAssertTrue(md.contains("92 / 100"))
        XCTAssertTrue(md.contains("## 2. macOS Security Baselines"))
        XCTAssertTrue(md.contains("## 3. Open Ports & Network Exposure"))
        XCTAssertTrue(md.contains("## 5. Deep Malware Scan"))
        XCTAssertTrue(md.contains("## 6. High-Risk Privacy Permissions Audit (TCC)"))
        XCTAssertTrue(md.contains("Office driver"))
    }

    func testPortRuntimeTargetExtractorIdentifiesNodeScriptsAndProjects() {
        let target1 = PortScannerService.extractRuntimeTarget(
            binaryName: "node",
            commandLine: "/Users/dds/.nvm/versions/node/v22.22.0/bin/node /Users/dds/data/ai/pop-agent/dist/server.js --port 5199",
            cwd: "/Users/dds/data/ai/pop-agent",
            home: "/Users/dds"
        )
        XCTAssertEqual(target1, "pop-agent/server.js")

        let target2 = PortScannerService.extractRuntimeTarget(
            binaryName: "node",
            commandLine: "node /Users/dds/.nvm/versions/node/v22/lib/node_modules/@opencode/cli/bin/opencode.js serve",
            cwd: "/Users/dds",
            home: "/Users/dds"
        )
        XCTAssertEqual(target2, "@opencode/cli")

        let target3 = PortScannerService.extractRuntimeTarget(
            binaryName: "python3",
            commandLine: "python3 -m http.server 8000",
            cwd: "/Users/dds/work/demo-site",
            home: "/Users/dds"
        )
        XCTAssertEqual(target3, "demo-site · http.server")
    }

    func testAppUpdateVersionComparisonAndManifestParsing() {
        XCTAssertTrue(AppUpdateService.isNewerVersion("0.0.2", than: "0.0.1"))
        XCTAssertTrue(AppUpdateService.isNewerVersion("v0.1.0", than: "0.0.9"))
        XCTAssertTrue(AppUpdateService.isNewerVersion("0.10.0", than: "0.2.0"))
        XCTAssertTrue(AppUpdateService.isNewerVersion("1.0.0", than: "1.0.0-beta.1"))
        XCTAssertFalse(AppUpdateService.isNewerVersion("0.0.1", than: "0.0.1"))
        XCTAssertFalse(AppUpdateService.isNewerVersion("0.0.1", than: "0.0.2"))
        XCTAssertFalse(AppUpdateService.isNewerVersion("1.0.0-beta.1", than: "1.0.0"))

        let manifestJSON = """
        {
          "version": "1.0.1",
          "tag": "v1.0.1",
          "sizeBytes": 12345678,
          "sha256": "5d7c6d9fbea8f0c297aeaa1e8d66804f01bd29e9696914165a4f1f4dc9831553",
          "notarized": false,
          "downloadUrl": "https://popmac.app/releases/v1.0.1/PopMac-1.0.1.dmg",
          "githubReleaseUrl": "https://github.com/duzhenxun/PopMac/releases/tag/v1.0.1"
        }
        """.data(using: .utf8)!
        let manifestInfo = AppUpdateService.parseOfficialManifest(manifestJSON)
        XCTAssertNotNil(manifestInfo)
        XCTAssertEqual(manifestInfo?.version, "1.0.1")
        XCTAssertEqual(manifestInfo?.sizeBytes, 12345678)
        XCTAssertEqual(manifestInfo?.downloadURL.absoluteString, "https://popmac.app/releases/v1.0.1/PopMac-1.0.1.dmg")

        let ghJSON = """
        {
          "tag_name": "v0.0.3",
          "draft": false,
          "prerelease": false,
          "html_url": "https://github.com/duzhenxun/PopMac/releases/tag/v0.0.3",
          "assets": [
            {
              "name": "PopMac-0.0.3-universal.dmg",
              "size": 9876543,
              "browser_download_url": "https://github.com/duzhenxun/PopMac/releases/download/v0.0.3/PopMac-0.0.3-universal.dmg"
            }
          ]
        }
        """.data(using: .utf8)!
        let ghInfo = AppUpdateService.parseGitHubRelease(ghJSON)
        XCTAssertNotNil(ghInfo)
        XCTAssertEqual(ghInfo?.version, "0.0.3")
        XCTAssertEqual(ghInfo?.sizeBytes, 9876543)
    }

    func testSimilarPhotoServiceDetectsVisuallySimilarAndKeepsHighestResolution() async throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("popmac-sim-test-\(UUID().uuidString)")
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }

        func writeSyntheticPNG(to url: URL, width: Int, height: Int, variant: Int) throws {
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            guard let ctx = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else {
                XCTFail("Failed to allocate CGContext")
                return
            }
            if variant == 0 || variant == 2 {
                // Same outdoor green background + dark blue graduation gown base
                ctx.setFillColor(red: 0.25, green: 0.65, blue: 0.28, alpha: 1)
                ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
                ctx.setFillColor(red: 0.08, green: 0.14, blue: 0.42, alpha: 1)
                ctx.fill(CGRect(x: width / 3, y: 0, width: width / 3, height: height * 2 / 3))
                // Face circle
                ctx.setFillColor(red: 0.92, green: 0.78, blue: 0.68, alpha: 1)
                ctx.fillEllipse(in: CGRect(x: width * 5 / 12, y: height * 2 / 3, width: width / 6, height: width / 6))

                if variant == 0 {
                    // Pose A: bright red bouquet held high on the left
                    ctx.setFillColor(red: 0.92, green: 0.14, blue: 0.18, alpha: 1)
                    ctx.fillEllipse(in: CGRect(x: width / 12, y: height / 2, width: width / 4, height: height / 3))
                } else {
                    // Pose B (same background & outfit!): holding bright yellow/white diploma in lower right + hat
                    ctx.setFillColor(red: 0.98, green: 0.92, blue: 0.22, alpha: 1)
                    ctx.fill(CGRect(x: width * 5 / 8, y: height / 8, width: width / 3, height: height / 3))
                    ctx.setFillColor(red: 0.05, green: 0.08, blue: 0.22, alpha: 1)
                    ctx.fill(CGRect(x: width / 4, y: height * 4 / 5, width: width / 2, height: height / 8))
                }
            } else {
                // Scene B: high-contrast black & white checkerboard pattern
                let cells = 12
                let cw = max(1, width / cells)
                let ch = max(1, height / cells)
                for r in 0..<cells {
                    for c in 0..<cells {
                        let isDark = (r + c) % 2 == 0
                        ctx.setFillColor(red: isDark ? 0.05 : 0.96, green: isDark ? 0.05 : 0.96, blue: isDark ? 0.08 : 0.94, alpha: 1)
                        ctx.fill(CGRect(x: c * cw, y: r * ch, width: cw, height: ch))
                    }
                }
            }
            // Add subtle texture so PNG exceeds minFileBytes (8 KB)
            for i in 0..<350 {
                let x = (i * 37) % width
                let y = (i * 53) % height
                let shade = CGFloat((i * 19) % 100) / 100.0
                ctx.setFillColor(red: shade, green: 1 - shade, blue: 0.4, alpha: 0.22)
                ctx.fill(CGRect(x: x, y: y, width: 3, height: 3))
            }
            guard let cgImage = ctx.makeImage(),
                  let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
                XCTFail("Failed to create PNG destination")
                return
            }
            CGImageDestinationAddImage(dest, cgImage, nil)
            XCTAssertTrue(CGImageDestinationFinalize(dest))
        }

        let hiRes = root.appendingPathComponent("poseA_hires.png")
        let loRes = root.appendingPathComponent("poseA_lores.png")
        let differentPose = root.appendingPathComponent("poseB_different_action.png")
        let distinct = root.appendingPathComponent("checkerboard.png")

        try writeSyntheticPNG(to: hiRes, width: 640, height: 480, variant: 0)
        try writeSyntheticPNG(to: loRes, width: 320, height: 240, variant: 0)
        try writeSyntheticPNG(to: differentPose, width: 640, height: 480, variant: 2)
        try writeSyntheticPNG(to: distinct, width: 480, height: 480, variant: 1)

        let service = SimilarPhotoService()
        let result = await service.scan(folder: root, sensitivity: .balanced, exclusions: []) { _ in }

        XCTAssertEqual(result.scannedPhotoCount, 4)
        XCTAssertEqual(result.groups.count, 1)
        let group = try XCTUnwrap(result.groups.first)
        XCTAssertEqual(group.photos.count, 2)
        XCTAssertEqual(group.photos[0].name, "poseA_hires.png")
        XCTAssertTrue(group.photos[0].isBestKeeper)
        XCTAssertFalse(group.photos[0].isSelectedForRemoval)
        XCTAssertEqual(group.photos[1].name, "poseA_lores.png")
        XCTAssertFalse(group.photos[1].isBestKeeper)
        XCTAssertGreaterThanOrEqual(group.photos[1].similarityPercent, 90)
        // Different pose with same background/outfit MUST NOT be merged into the group
        XCTAssertFalse(group.photos.contains(where: { $0.name == "poseB_different_action.png" }))
    }

    func testSimilarPhotoFormatStringsAcrossAllSevenLanguages() {
        let original = L10n.shared.language
        defer { L10n.setLanguage(original) }

        for lang in AppLanguage.allCases {
            L10n.setLanguage(lang)
            XCTAssertFalse(L10n.t("cleaner.tab.similarPhotos").contains("cleaner.tab."))
            XCTAssertFalse(L10n.fmt("sim.heroFound", 3, "18.5 MB").isEmpty)
            XCTAssertFalse(L10n.fmt("sim.confirmMsg", 5, "18.5 MB").isEmpty)
            XCTAssertFalse(L10n.fmt("sim.progressCount", 10, 50).isEmpty)
            XCTAssertFalse(L10n.fmt("sim.groupTitle", 1, 3).isEmpty)
            XCTAssertFalse(L10n.fmt("sim.similarityBadge", 92).isEmpty)
            XCTAssertFalse(L10n.fmt("sim.trashDoneToast", 4, "12.3 MB").isEmpty)
            XCTAssertFalse(L10n.fmt("res.pausedSnapshotAt", "15:30:00").isEmpty)
            XCTAssertFalse(L10n.fmt("res.diskCumTotal", "1.2 GB", "420 MB").isEmpty)
            XCTAssertFalse(L10n.fmt("res.netCumTotal", "512 MB", "88 MB").isEmpty)
        }
    }

    func testNettopParserHandlesSpacedAndDottedProcessNames() {
        let sample = """
        ,bytes_in,bytes_out,
        apsd.152,2402475,621116,
        com.cisco.anyco.311,1024,2048,
        Google Chrome H.28258,508925399,1290811,
        DingTalk.45618,152541,111511518,
        invalidline
        """
        let rows = NetworkIOMonitorCollector.parseNettopOutput(sample)
        XCTAssertEqual(rows.count, 4)
        XCTAssertEqual(rows[0].pid, 152)
        XCTAssertEqual(rows[0].rawName, "apsd")
        XCTAssertEqual(rows[0].bytesIn, 2402475)
        XCTAssertEqual(rows[1].pid, 311)
        XCTAssertEqual(rows[1].rawName, "com.cisco.anyco")
        XCTAssertEqual(rows[2].pid, 28258)
        XCTAssertEqual(rows[2].rawName, "Google Chrome H")
        XCTAssertEqual(rows[2].bytesIn, 508925399)
        XCTAssertEqual(rows[3].pid, 45618)
        XCTAssertEqual(rows[3].bytesOut, 111511518)
    }

    func testSharePlatformCopyAndQRGenerator() {
        let shareURL = "https://popmac.app/?ref=K7M3"
        let forbiddenSubstrings = ["5 次", "免费 AI", "试用次数", "trial", "trials", "credit", "credits"]

        // Region-adaptive platform routing: Chinese -> WeChat/XHS/Douyin/X; Overseas -> X/Reddit/Threads/ShortLink
        XCTAssertEqual(SharePlatform.platforms(for: .zhHans), [.wechat, .xiaohongshu, .douyin, .x])
        XCTAssertEqual(SharePlatform.platforms(for: .zhHant), [.wechat, .xiaohongshu, .douyin, .x])
        for overseasLang in [AppLanguage.en, .de, .fr, .ja, .ko] {
            XCTAssertEqual(
                SharePlatform.platforms(for: overseasLang),
                [.x, .reddit, .threads, .link],
                "Overseas language \(overseasLang.rawValue) should expose X, Reddit, Threads, Short Link"
            )
        }

        for lang in AppLanguage.allCases {
            for platform in SharePlatform.allCases {
                let text = platform.buildCopy(freedText: "18.6 GB", code: "K7M3", shareURL: shareURL, language: lang)
                XCTAssertTrue(text.contains("18.6 GB"), "Copy for \(platform.rawValue) (\(lang.rawValue)) should contain freed size")

                for banned in forbiddenSubstrings {
                    XCTAssertFalse(
                        text.localizedCaseInsensitiveContains(banned),
                        "Share copy for \(platform.rawValue) (\(lang.rawValue)) must never mention '\(banned)'"
                    )
                }

                switch platform {
                case .wechat, .x, .reddit, .threads, .link:
                    XCTAssertTrue(platform.includesQRCode)
                    XCTAssertTrue(text.contains(shareURL))
                case .xiaohongshu, .douyin:
                    XCTAssertFalse(platform.includesQRCode)
                    XCTAssertFalse(text.contains("https://"))
                    XCTAssertTrue(text.contains("#"))
                    XCTAssertTrue(text.contains("K7M3"))
                }
            }
        }

        let qrImage = PopMacQRGenerator.makeQRImage(from: shareURL, size: 200)
        XCTAssertNotNil(qrImage)
        XCTAssertGreaterThanOrEqual(qrImage?.size.width ?? 0, 100)
    }

    func testShareFormatStringsAcrossAllSevenLanguages() {
        let original = L10n.shared.language
        defer { L10n.setLanguage(original) }

        for lang in AppLanguage.allCases {
            L10n.setLanguage(lang)
            XCTAssertFalse(L10n.t("cloud.memberBadge").contains("cloud."))
            XCTAssertFalse(L10n.t("cloud.loginRequiredClean").contains("cloud."))
            XCTAssertFalse(L10n.t("cloud.loginRequiredShare").contains("cloud."))
            XCTAssertFalse(L10n.t("share.prePayBindTitle").contains("share."))
            XCTAssertFalse(L10n.t("menu.language").contains("menu."))
            XCTAssertFalse(L10n.t("menu.file").contains("menu."))
            XCTAssertFalse(L10n.t("menu.edit").contains("menu."))
            XCTAssertFalse(L10n.t("menu.view").contains("menu."))
            XCTAssertFalse(L10n.t("menu.window").contains("menu."))
            XCTAssertFalse(L10n.t("menu.help").contains("menu."))
            XCTAssertFalse(L10n.t("menu.quitApp").contains("menu."))
            XCTAssertFalse(L10n.t("share.centerTitle").contains("share."))
            XCTAssertFalse(L10n.fmt("share.centerSub", 50).isEmpty)
            XCTAssertFalse(L10n.fmt("share.heroDesc", 50, "$10.00").isEmpty)
            XCTAssertFalse(L10n.fmt("share.payout.thresholdHint", "$10.00").isEmpty)
            XCTAssertFalse(L10n.fmt("share.payout.availBadge", "$12.50").isEmpty)
            XCTAssertFalse(L10n.fmt("share.payout.submittedToast", "$12.50").isEmpty)
            XCTAssertFalse(L10n.t("share.payout.alipay").contains("share."))
            XCTAssertFalse(L10n.t("share.payout.paypal").contains("share."))
            XCTAssertFalse(L10n.fmt("share.invitedStat", 12).isEmpty)
            XCTAssertFalse(L10n.fmt("share.paidStat", 4).isEmpty)
            XCTAssertFalse(L10n.fmt("share.codeSavedToast", "K7M3").isEmpty)
            XCTAssertFalse(L10n.fmt("share.posterSavedToast", "poster.png").isEmpty)
        }
    }

    func testTrimChatHistoryCapsAtTenRoundsAndDropsErrorBubbles() {
        var history: [AIChatMessage] = []
        for i in 1...13 {
            history.append(AIChatMessage(isUser: true, content: "Q\(i)"))
            history.append(AIChatMessage(isUser: false, content: i == 5 ? "⚠️ network error" : "A\(i)"))
        }
        history.append(AIChatMessage(isUser: true, content: "   "))
        // Leading assistant after dropping earlier turns must also be trimmed
        let trimmed = AIAssistantService.trimChatHistory(history, maxRounds: 10)
        XCTAssertLessThanOrEqual(trimmed.count, 20)
        XCTAssertEqual(trimmed.first?.isUser, true)
        XCTAssertFalse(trimmed.contains { $0.content.hasPrefix("⚠️") })
        XCTAssertEqual(trimmed.last?.content, "A13")
        XCTAssertEqual(trimmed.first?.content, "Q4")
    }

    func testFormatTopProcessesSummaryRanksMemoryAndCPUAndCapsAtTen() {
        let empty = AppViewModel.formatTopProcessesSummary(from: [])
        XCTAssertEqual(empty.memory, "None")
        XCTAssertEqual(empty.cpu, "None")

        var items: [ProcessItem] = []
        for i in 1...12 {
            items.append(ProcessItem(
                pid: Int32(1000 + i),
                name: "Proc\(i)",
                executablePath: "/usr/bin/proc\(i)",
                appBundlePath: nil,
                cpuPercent: Double(13 - i) * 5.0,
                memoryBytes: Int64(i) * 100 * 1024 * 1024,
                isSystemProtected: false
            ))
        }

        let summary = AppViewModel.formatTopProcessesSummary(from: items, limit: 10)
        let memParts = summary.memory.components(separatedBy: "; ")
        let cpuParts = summary.cpu.components(separatedBy: "; ")

        XCTAssertEqual(memParts.count, 10)
        XCTAssertEqual(cpuParts.count, 10)
        XCTAssertTrue(memParts.first?.hasPrefix("Proc12 (PID 1012,") == true)
        XCTAssertFalse(summary.memory.contains("Proc1 ("))
        XCTAssertFalse(summary.memory.contains("Proc2 ("))
        XCTAssertTrue(cpuParts.first?.hasPrefix("Proc1 (PID 1001, CPU 60.0%") == true)
        XCTAssertFalse(summary.cpu.contains("Proc11 ("))
        XCTAssertFalse(summary.cpu.contains("Proc12 ("))
    }

    func testReadOnlyToolAllowlistContainsExactlyEightSafeTools() {
        let names = Set(PopMacReadOnlyTool.allCases.map(\.rawValue))
        XCTAssertEqual(names.count, 8)
        let forbidden = ["read_file", "shell", "bash", "exec", "cat", "grep", "kill_process", "delete_file", "write_file", "get_env"]
        for name in forbidden {
            XCTAssertFalse(names.contains(name), "Forbidden tool must not exist: \(name)")
            XCTAssertNil(PopMacReadOnlyTool(rawValue: name))
        }

        let allSpecs = PopMacReadOnlyTool.openAIToolsPayload(allowDiskScan: true)
        let noDiskSpecs = PopMacReadOnlyTool.openAIToolsPayload(allowDiskScan: false)
        XCTAssertEqual(allSpecs.count, 8)
        XCTAssertEqual(noDiskSpecs.count, 5)
    }

    func testPrivacyRedactorBlocksSensitivePathsAndRedactsHomeDir() {
        XCTAssertTrue(PopMacPrivacyRedactor.isSensitivePath("/Users/alice/.ssh/id_ed25519"))
        XCTAssertTrue(PopMacPrivacyRedactor.isSensitivePath("/Users/alice/work/app/.env"))
        XCTAssertTrue(PopMacPrivacyRedactor.isSensitivePath("/Users/alice/work/app/.env.production"))
        XCTAssertTrue(PopMacPrivacyRedactor.isSensitivePath("/Users/alice/Library/Keychains/login.keychain-db"))
        XCTAssertTrue(PopMacPrivacyRedactor.isSensitivePath("/Users/alice/.aws/credentials"))
        XCTAssertEqual(
            PopMacPrivacyRedactor.redactPath("/Users/alice/.ssh/id_rsa", homeDirectory: "/Users/alice"),
            PopMacPrivacyRedactor.redactedSensitivePath
        )
        XCTAssertEqual(
            PopMacPrivacyRedactor.redactPath("/Users/alice/Downloads/installer.dmg", homeDirectory: "/Users/alice"),
            "~/Downloads/installer.dmg"
        )
        XCTAssertEqual(
            PopMacPrivacyRedactor.redactPath("/Users/bob/Desktop/movie.mp4", homeDirectory: "/Users/alice"),
            "~/Desktop/movie.mp4"
        )

        let huge = ["data": String(repeating: "a", count: 6000)]
        let clipped = PopMacPrivacyRedactor.encodeSanitized(huge)
        XCTAssertLessThanOrEqual(clipped.count, PopMacReadOnlyTool.maxToolResultChars)
        XCTAssertTrue(clipped.contains("\"truncated\":true"))
    }

    @MainActor
    func testReadOnlyToolExecutorRejectsUnknownToolsAndRespectsAllowDiskScan() async {
        let vm = AppViewModel()

        for dangerous in ["read_file", "shell", "bash", "exec", "kill_process"] {
            let req = AIToolCallRequest(id: "c_\(dangerous)", name: dangerous, argumentsJSON: "{}")
            let res = await vm.executeReadOnlyTool(req, allowDiskScan: true)
            XCTAssertTrue(res.sanitizedJSON.contains("tool_not_allowed"), "Expected tool_not_allowed for \(dangerous)")
        }

        for diskTool in ["get_junk_summary", "get_large_files_summary", "get_duplicate_or_photo_summary"] {
            let req = AIToolCallRequest(id: "c_\(diskTool)", name: diskTool, argumentsJSON: "{\"kind\":\"duplicates\"}")
            let res = await vm.executeReadOnlyTool(req, allowDiskScan: false)
            XCTAssertTrue(res.sanitizedJSON.contains("disk_scan_disabled"), "Expected disk_scan_disabled for \(diskTool)")
        }

        // Verify pure system metrics tool executes cleanly and contains zero raw paths
        let healthReq = AIToolCallRequest(id: "c_health", name: "get_system_health", argumentsJSON: "{}")
        let healthRes = await vm.executeReadOnlyTool(healthReq, allowDiskScan: false)
        XCTAssertTrue(healthRes.sanitizedJSON.contains("memoryPercent"))
        XCTAssertFalse(healthRes.sanitizedJSON.contains("/Users/"))
    }

    func testEncryptedSessionStorageRoundTripIsCiphertextAndOwnerOnly() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("popmac-session-test-\(UUID().uuidString)", isDirectory: true)
        let sessionURL = tmpDir.appendingPathComponent(".session.dat", isDirectory: false)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let sampleToken = "pm_live_secret_token_9876543210_abcdef"
        PopMacCloudKeychain.saveToken(sampleToken, fileURL: sessionURL)

        // Round-trip decrypts cleanly without Keychain
        XCTAssertEqual(PopMacCloudKeychain.loadToken(fileURL: sessionURL), sampleToken)

        // Raw file on disk must be AES-GCM ciphertext, never plaintext
        let rawBytes = try Data(contentsOf: sessionURL)
        let rawText = String(decoding: rawBytes, as: UTF8.self)
        XCTAssertFalse(rawText.contains(sampleToken))
        XCTAssertFalse(rawText.contains("pm_live_secret"))

        // POSIX permissions must be owner-only (0600)
        let attrs = try FileManager.default.attributesOfItem(atPath: sessionURL.path)
        let posix = (attrs[.posixPermissions] as? NSNumber)?.intValue ?? 0
        XCTAssertEqual(posix & 0o777, 0o600)

        // Clear deletes file and load returns nil
        PopMacCloudKeychain.clearToken(fileURL: sessionURL)
        XCTAssertNil(PopMacCloudKeychain.loadToken(fileURL: sessionURL))
        XCTAssertFalse(FileManager.default.fileExists(atPath: sessionURL.path))
    }

    func testQuickCheckNavigationOrderDiskCapacityAndCleanSelectedCopy() {
        XCTAssertEqual(
            NavSection.allCases,
            [.home, .cleaner, .risk, .uninstaller, .resources, .logs, .aiAssistant, .settings]
        )

        let disk = LiveTelemetryCollector.readDiskCapacity()
        XCTAssertGreaterThan(disk.total, 0)
        XCTAssertGreaterThanOrEqual(disk.used, 0)

        let prev = L10n.current
        defer { L10n.setLanguage(prev) }

        XCTAssertEqual(L10n.t("nav.home", lang: .en), "Quick Check")
        XCTAssertEqual(L10n.t("nav.home", lang: .zhHans), "一键体检")
        XCTAssertEqual(L10n.t("nav.home", lang: .zhHant), "一鍵體檢")

        L10n.setLanguage(.zhHans)
        let cleanBtnZH = L10n.fmt("home.cleanAllBtn", "2.66 GB")
        XCTAssertEqual(cleanBtnZH, "清理选中 (2.66 GB)")
        XCTAssertFalse(cleanBtnZH.contains("全部"))
        XCTAssertEqual(L10n.t("home.card.cleanNow"), "清理选中")

        L10n.setLanguage(.en)
        XCTAssertEqual(L10n.fmt("home.cleanAllBtn", "2.66 GB"), "Clean Selected (2.66 GB)")
        XCTAssertEqual(L10n.t("home.card.cleanNow"), "Clean Selected")
    }

    func testUpdateHighlightsExtractorCapsAtThreeAndLocalizesBilingualNotes() {
        let sampleNotes = """
        ## PopMac v1.0.6 (macOS Universal)

        ### Highlights / 本次更新亮点

        - **3-in-1 Quick Check / 全新一键体检首页**：一次点击并发执行三项核心扫描。
        - **Persistent Cache / 扫描结果持久化回显**：重开应用直接回显上次扫描或清理后结果。
        - **Top-Bar Restart Pill / 顶栏重启更新胶囊**：后台静默准备更新，悬停展示最多3条摘要。
        - **Extra Item / 第四条更新说明**：超过三条时显示省略号。

        ### Installation / 安装说明
        1. Drag PopMac.app into Applications.
        """

        XCTAssertEqual(AppUpdateService.formatPublishedDate("2026-12-25T03:28:19Z"), "2026-12-25")

        let zh = AppUpdateService.extractTopHighlights(from: sampleNotes, language: .zhHans, maxItems: 3)
        XCTAssertEqual(zh.items.count, 3)
        XCTAssertTrue(zh.hasMore)
        XCTAssertTrue(zh.items[0].contains("全新一键体检首页"))
        XCTAssertFalse(zh.items[0].contains("3-in-1 Quick Check"))

        let en = AppUpdateService.extractTopHighlights(from: sampleNotes, language: .en, maxItems: 3)
        XCTAssertEqual(en.items.count, 3)
        XCTAssertTrue(en.hasMore)
        XCTAssertEqual(en.items[0], "3-in-1 Quick Check")
    }

    func testResourceOptimizerClassifiesLeakedTabDockerVMStaleDevAndSystemBloat() {
        var telemetry = TelemetrySnapshot()
        telemetry.memoryTotalBytes = 16 * 1_073_741_824
        telemetry.memoryUsedBytes = Int64(Double(telemetry.memoryTotalBytes) * 0.89)
        telemetry.swapUsedBytes = 8_184 * 1_048_576
        telemetry.swapTotalBytes = 9_216 * 1_048_576
        telemetry.memoryPressureLevel = 2

        let processes: [ResourceOptimizerService.RawProcessSnapshot] = [
            // Protected system UI processes that grew over 29 days of uptime
            .init(
                pid: 180, ppid: 1, name: "WindowServer",
                executablePath: "/System/Library/PrivateFrameworks/SkyLight.framework/Resources/WindowServer",
                appBundlePath: nil, bundleIdentifier: nil,
                physFootprintBytes: 1_210 * 1_048_576, residentBytes: 160 * 1_048_576,
                cpuPercent: 46.0, elapsedSeconds: 29 * 86_400, isSystemProtected: true
            ),
            .init(
                pid: 185, ppid: 1, name: "loginwindow",
                executablePath: "/System/Library/CoreServices/loginwindow.app/Contents/MacOS/loginwindow",
                appBundlePath: "/System/Library/CoreServices/loginwindow.app", bundleIdentifier: nil,
                physFootprintBytes: 2_030 * 1_048_576, residentBytes: 35 * 1_048_576,
                cpuPercent: 3.7, elapsedSeconds: 29 * 86_400, isSystemProtected: true
            ),
            // Chrome main process (must NOT be classified as a leaked tab)
            .init(
                pid: 28238, ppid: 1, name: "Google Chrome",
                executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
                appBundlePath: "/Applications/Google Chrome.app", bundleIdentifier: "com.google.Chrome",
                physFootprintBytes: 1_500 * 1_048_576, residentBytes: 270 * 1_048_576,
                cpuPercent: 8.6, elapsedSeconds: 5 * 86_400, isSystemProtected: false
            ),
            // Leaked single Chrome renderer tab (3.1 GB -> safe auto-selected)
            .init(
                pid: 87737, ppid: 28238, name: "Google Chrome Helper (Renderer)",
                executablePath: "/Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Framework.framework/Helpers/Google Chrome Helper (Renderer).app/Contents/MacOS/Google Chrome Helper (Renderer)",
                appBundlePath: "/Applications/Google Chrome.app", bundleIdentifier: nil,
                physFootprintBytes: 3_137 * 1_048_576, residentBytes: 105 * 1_048_576,
                cpuPercent: 0.2, elapsedSeconds: 4 * 86_400, isSystemProtected: false
            ),
            // Docker Desktop + Apple Virtualization VM XPC (should merge into single Docker Desktop group, default unchecked)
            .init(
                pid: 25279, ppid: 1, name: "Docker",
                executablePath: "/Applications/Docker.app/Contents/MacOS/Docker",
                appBundlePath: "/Applications/Docker.app", bundleIdentifier: "com.docker.docker",
                physFootprintBytes: 200 * 1_048_576, residentBytes: 12 * 1_048_576,
                cpuPercent: 0.1, elapsedSeconds: 19 * 3600, isSystemProtected: false
            ),
            .init(
                pid: 25392, ppid: 25382, name: "com.apple.Virtualization.VirtualMachine",
                executablePath: "/System/Library/Frameworks/Virtualization.framework/Versions/A/XPCServices/com.apple.Virtualization.VirtualMachine.xpc/Contents/MacOS/com.apple.Virtualization.VirtualMachine",
                appBundlePath: nil, bundleIdentifier: nil,
                physFootprintBytes: 4_134 * 1_048_576, residentBytes: 364 * 1_048_576,
                cpuPercent: 12.0, elapsedSeconds: 19 * 3600, isSystemProtected: false
            ),
            // Stale 13-day Vite dev server (636 MB -> default unchecked)
            .init(
                pid: 66825, ppid: 66776, name: "node",
                executablePath: "/Users/dds/.nvm/versions/node/v22.22.0/bin/node",
                appBundlePath: nil, bundleIdentifier: nil,
                physFootprintBytes: 636 * 1_048_576, residentBytes: 50 * 1_048_576,
                cpuPercent: 0.0, elapsedSeconds: 13 * 86_400 + 18 * 3600, isSystemProtected: false,
                commandLine: "node /Users/dds/data/ai/pop-agent/node_modules/.bin/vite --port 5199"
            )
        ]

        let report = ResourceOptimizerService.analyze(
            processes: processes,
            telemetry: telemetry,
            reclaimableCacheBytes: 1_800 * 1_048_576,
            uptimeSeconds: 29 * 86_400,
            frontmostBundleID: "com.google.Chrome",
            selfPID: 99999
        )

        XCTAssertTrue(report.hasStutterRisk)
        XCTAssertLessThan(report.fluencyScore, 65)
        XCTAssertEqual(report.uptimeDays, 29)
        XCTAssertEqual(report.leakedTabCount, 1)
        XCTAssertEqual(report.staleDevCount, 1)

        // Verify leaked tab only targets Renderer PID 87737 and is default-selected safe auto
        let leaked = report.items.first(where: { $0.category == .leakedBrowserTab })
        XCTAssertNotNil(leaked)
        XCTAssertEqual(leaked?.pids, [87737])
        XCTAssertEqual(leaked?.isSafeAuto, true)
        XCTAssertEqual(leaked?.isSelected, true)

        // Verify Docker VM merged into Docker Desktop with > 4GB total and default unchecked
        let docker = report.items.first(where: { $0.category == .heavyBackgroundApp && $0.title == "Docker Desktop" })
        XCTAssertNotNil(docker)
        XCTAssertGreaterThan(docker?.memoryBytes ?? 0, 4_200 * 1_048_576)
        XCTAssertEqual(docker?.isSafeAuto, false)
        XCTAssertEqual(docker?.isSelected, false)

        // Verify frontmost app (Chrome) is NOT listed as a quit-target heavyBackgroundApp
        XCTAssertNil(report.items.first(where: { $0.category == .heavyBackgroundApp && $0.bundleIdentifier == "com.google.Chrome" }))

        // Verify stale Vite dev server recognized with friendly title and default unchecked
        let vite = report.items.first(where: { $0.category == .staleDevProcess })
        XCTAssertNotNil(vite)
        XCTAssertTrue(vite?.title.contains("Vite Dev Server") == true)
        XCTAssertEqual(vite?.isSelected, false)

        // Verify both High Swap and Long Uptime system advisories triggered
        XCTAssertTrue(report.advisories.contains { $0.id == "adv.high_swap" && $0.severity == .critical })
        XCTAssertTrue(report.advisories.contains { $0.id == "adv.long_uptime_bloat" && $0.severity == .critical })

        // Verify key localization entries resolve cleanly without raw keys
        XCTAssertNotEqual(L10n.t("opt.title", lang: .zhHans), "opt.title")
        XCTAssertNotEqual(L10n.t("opt.title", lang: .en), "opt.title")
        XCTAssertNotEqual(L10n.t("opt.menubarBoostBtn", lang: .ja), "opt.menubarBoostBtn")
    }

    func testResourceOptimizerSmoothSystemHasNoStutterRisk() {
        var telemetry = TelemetrySnapshot()
        telemetry.memoryTotalBytes = 16 * 1_073_741_824
        telemetry.memoryUsedBytes = 7 * 1_073_741_824
        telemetry.swapUsedBytes = 128 * 1_048_576
        telemetry.memoryPressureLevel = 1

        let report = ResourceOptimizerService.analyze(
            processes: [],
            telemetry: telemetry,
            reclaimableCacheBytes: 120 * 1_048_576,
            uptimeSeconds: 2 * 86_400,
            frontmostBundleID: nil,
            selfPID: 99999
        )

        XCTAssertFalse(report.hasStutterRisk)
        XCTAssertEqual(report.fluencyScore, 100)
        XCTAssertTrue(report.advisories.isEmpty)
        XCTAssertTrue(report.items.isEmpty)
    }

    func testUninstallerPermissionDetectionAndElevatedTrashCommandEscaping() {
        let cocoaNoPerm = NSError(domain: NSCocoaErrorDomain, code: NSFileWriteNoPermissionError, userInfo: nil)
        let posixEacces = NSError(domain: NSPOSIXErrorDomain, code: Int(EACCES), userInfo: nil)
        let unrelatedErr = NSError(domain: NSCocoaErrorDomain, code: NSFileNoSuchFileError, userInfo: nil)

        XCTAssertTrue(AppUninstallerService.isPermissionDeniedError(cocoaNoPerm))
        XCTAssertTrue(AppUninstallerService.isPermissionDeniedError(posixEacces))
        XCTAssertFalse(AppUninstallerService.isPermissionDeniedError(unrelatedErr))

        let cmd = AppUninstallerService.buildElevatedTrashShellCommand(
            paths: [
                "/Applications/Developer.app",
                "/Applications/Unzip - RAR ZIP 7Z Unarchiver.app",
                "/Applications/Bob's Tool.app"
            ],
            trashDir: "/Users/dds/.Trash",
            uid: 501,
            gid: 20,
            timestampSuffix: "20261225-151500"
        )
        XCTAssertTrue(cmd.contains("'/Applications/Developer.app'"))
        XCTAssertTrue(cmd.contains("'/Applications/Unzip - RAR ZIP 7Z Unarchiver.app'"))
        XCTAssertTrue(cmd.contains("'/Applications/Bob'\\''s Tool.app'"))
        XCTAssertTrue(cmd.contains("/bin/mv --"))
        XCTAssertTrue(cmd.contains("/usr/sbin/chown -R 501:20"))

        // Verify Mac App Store receipt detection marks bundle as requiring admin auth
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("popmac-mas-test-\(UUID().uuidString)")
        let normalApp = tmpDir.appendingPathComponent("Normal.app")
        let masApp = tmpDir.appendingPathComponent("StoreApp.app")
        let receiptDir = masApp.appendingPathComponent("Contents/_MASReceipt")
        try? FileManager.default.createDirectory(at: normalApp, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: receiptDir, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: receiptDir.appendingPathComponent("receipt").path, contents: Data([0x01]))
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        XCTAssertFalse(AppUninstallerService.requiresAdminAuthorization(at: normalApp.path))
        XCTAssertTrue(AppUninstallerService.requiresAdminAuthorization(at: masApp.path))
        XCTAssertEqual(L10n.t("uninst.requiresAdminBadge", lang: .zhHans), "需系统授权")
    }

    func testStartupAttributionPreventsMultiProductVendorMismatchAndBuildsElevatedCommands() {
        let appIndex: [StartupManagerService.InstalledAppEntry] = [
            .init(
                bundleID: "com.tencent.webplusdevtools",
                displayName: "Wechat Devtools",
                bundleBaseName: "wechatwebdevtools",
                appPath: "/Applications/wechatwebdevtools.app"
            ),
            .init(
                bundleID: "com.lemon.lvpro",
                displayName: "剪映专业版",
                bundleBaseName: "videofusion-macos",
                appPath: "/Applications/VideoFusion-macOS.app"
            ),
            .init(
                bundleID: "com.docker.docker",
                displayName: "Docker",
                bundleBaseName: "docker",
                appPath: "/Applications/Docker.app"
            )
        ]

        // Uninstalled Tencent Lemon daemon must NOT misattribute to Wechat Devtools via `com.tencent.`
        let lemonAttr = StartupManagerService.resolveAppAttribution(
            label: "com.tencent.Lemon.listen",
            program: "/Library/Application Support/Lemon/LemonDaemon",
            arguments: ["/Library/Application Support/Lemon/LemonDaemon"],
            plist: [:],
            appIndex: appIndex
        )
        XCTAssertNil(lemonAttr.appName)
        XCTAssertNil(lemonAttr.appPath)

        // Single-product vendor helper (com.docker.vmnetd) should still attribute cleanly to Docker
        let dockerAttr = StartupManagerService.resolveAppAttribution(
            label: "com.docker.vmnetd",
            program: "/Library/PrivilegedHelperTools/com.docker.vmnetd",
            arguments: [],
            plist: [:],
            appIndex: appIndex
        )
        XCTAssertEqual(dockerAttr.appName, "Docker")

        let daemonItem = StartupItem(
            id: "/Library/LaunchDaemons/com.tencent.LemonDaemon.plist",
            label: "com.tencent.LemonDaemon",
            displayName: "LemonDaemon",
            programPath: "/Library/Application Support/Lemon/LemonDaemon",
            arguments: [],
            plistPath: "/Library/LaunchDaemons/com.tencent.LemonDaemon.plist",
            domain: .systemDaemon,
            isEnabled: true,
            isRunning: true,
            runAtLoad: true,
            keepAlive: true,
            codeSign: .validThirdParty,
            signerAuthority: "Developer ID Application: Tencent",
            appName: nil,
            appPath: nil
        )
        let appleItem = StartupItem(
            id: "/System/Library/LaunchDaemons/com.apple.Finder.plist",
            label: "com.apple.Finder",
            displayName: "Finder",
            programPath: "/System/Library/CoreServices/Finder.app",
            arguments: [],
            plistPath: "/System/Library/LaunchDaemons/com.apple.Finder.plist",
            domain: .systemDaemon,
            isEnabled: true,
            isRunning: true,
            runAtLoad: true,
            keepAlive: false,
            codeSign: .apple,
            signerAuthority: "Software Signing",
            appName: nil,
            appPath: nil
        )

        XCTAssertTrue(StartupManagerService.isManageableThirdPartyPlist(daemonItem))
        XCTAssertFalse(StartupManagerService.isManageableThirdPartyPlist(appleItem))

        let disableCmd = StartupManagerService.buildElevatedToggleShellCommand(item: daemonItem, enabled: false, uid: 501)
        XCTAssertTrue(disableCmd.contains("PlistBuddy"))
        XCTAssertTrue(disableCmd.contains("Set :Disabled true"))
        XCTAssertTrue(disableCmd.contains("/bin/launchctl bootout system"))
        XCTAssertTrue(disableCmd.contains("/bin/launchctl disable 'system/com.tencent.LemonDaemon'"))

        let trashCmd = StartupManagerService.buildElevatedTrashStartupCommand(
            items: [daemonItem],
            trashDir: "/Users/dds/.Trash",
            uid: 501,
            gid: 20,
            timestampSuffix: "1798184000"
        )
        XCTAssertTrue(trashCmd.contains("/bin/launchctl bootout system"))
        XCTAssertTrue(trashCmd.contains("/bin/mv -- '/Library/LaunchDaemons/com.tencent.LemonDaemon.plist'"))
        XCTAssertTrue(trashCmd.contains("/usr/sbin/chown 501:20"))
    }
}
