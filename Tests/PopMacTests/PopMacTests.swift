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
}
