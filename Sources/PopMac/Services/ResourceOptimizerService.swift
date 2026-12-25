import AppKit
import Darwin
import Foundation

/// Diagnoses real macOS slowdown causes (memory pressure, high swap, leaked browser renderers,
/// heavy background apps/VMs, stale dev server processes, and long-uptime system bloat)
/// and executes safe, tiered resource optimization actions.
actor ResourceOptimizerService {
    struct RawProcessSnapshot: Sendable {
        let pid: Int32
        let ppid: Int32
        let name: String
        let executablePath: String
        let appBundlePath: String?
        let bundleIdentifier: String?
        let physFootprintBytes: Int64
        let residentBytes: Int64
        let cpuPercent: Double
        let elapsedSeconds: TimeInterval
        let isSystemProtected: Bool
        var commandLine: String? = nil

        /// Best real memory footprint matching Activity Monitor (`MEM`).
        var effectiveMemoryBytes: Int64 {
            physFootprintBytes > 0 ? physFootprintBytes : residentBytes
        }
    }

    struct OptimizationThresholds: Sendable {
        static let leakedBrowserTabBytes: Int64 = 1_200_000_000        // 1.2 GB single renderer tab
        static let heavyBackgroundAppBytes: Int64 = 1_000_000_000      // 1.0 GB aggregated background app / VM
        static let staleDevMinElapsed: TimeInterval = 24 * 3600        // >= 24 hours
        static let staleDevMinBytes: Int64 = 120 * 1_048_576           // >= 120 MB
        static let runawayCPUPercent: Double = 95.0                    // >= 95% single process CPU
        static let swapWarnBytes: Int64 = 4 * 1_073_741_824            // 4 GB swap warning
        static let swapCriticalBytes: Int64 = 6 * 1_073_741_824        // 6 GB swap critical
        static let uptimeWarnDays: Int = 7
        static let systemProcessBloatBytes: Int64 = 1_000_000_000      // 1.0 GB WindowServer + loginwindow
        static let memoryCacheMinimumBytes: Int64 = 256 * 1_048_576    // 256 MB reclaimable cache
    }

    // MARK: - Live System Scan

    func scan(
        telemetry: TelemetrySnapshot,
        liveProcesses: [ProcessItem] = [],
        frontmostBundleID: String? = nil
    ) async -> ResourceOptimizationScanReport {
        let cpuByPID = Dictionary(uniqueKeysWithValues: liveProcesses.map { ($0.pid, $0.cpuPercent) })
        let rawSnapshots = collectNativeProcesses(cpuByPID: cpuByPID)
        let reclaimableCache = Self.readReclaimableMemoryCacheBytes()
        let uptime = ProcessInfo.processInfo.systemUptime

        // Enrich only the few stale dev process candidates with full command line via a single lightweight `ps` call
        let staleCandidatePIDs = rawSnapshots
            .filter { Self.isStaleDevCandidate($0) }
            .map(\.pid)
        let cmdMap = staleCandidatePIDs.isEmpty ? [:] : Self.readCommandLines(for: staleCandidatePIDs)
        let enriched = rawSnapshots.map { snap -> RawProcessSnapshot in
            var copy = snap
            if let cmd = cmdMap[snap.pid], !cmd.isEmpty {
                copy.commandLine = cmd
            }
            return copy
        }

        return Self.analyze(
            processes: enriched,
            telemetry: telemetry,
            reclaimableCacheBytes: reclaimableCache,
            uptimeSeconds: uptime,
            frontmostBundleID: frontmostBundleID,
            selfPID: ProcessInfo.processInfo.processIdentifier
        )
    }

    // MARK: - Pure Deterministic Analysis Engine (Unit-Testable)

    nonisolated static func analyze(
        processes: [RawProcessSnapshot],
        telemetry: TelemetrySnapshot,
        reclaimableCacheBytes: Int64,
        uptimeSeconds: TimeInterval,
        frontmostBundleID: String?,
        selfPID: Int32
    ) -> ResourceOptimizationScanReport {
        var items: [ResourceOptimizationItem] = []
        var consumedPIDs = Set<Int32>()

        // Measure WindowServer & loginwindow bloat for system health advisory
        var windowServerBytes: Int64 = 0
        var loginWindowBytes: Int64 = 0
        for p in processes {
            let lower = p.name.lowercased()
            if lower == "windowserver" {
                windowServerBytes += p.effectiveMemoryBytes
            } else if lower == "loginwindow" {
                loginWindowBytes += p.effectiveMemoryBytes
            }
        }

        // 1. Safe System Memory Cache & DNS Optimization (always available when reclaimable cache >= 256MB or memory >= 70% or swap >= 1GB)
        if reclaimableCacheBytes >= OptimizationThresholds.memoryCacheMinimumBytes
            || telemetry.memoryPercent >= 70
            || telemetry.swapUsedBytes >= 1_073_741_824 {
            let displayBytes = max(reclaimableCacheBytes, 0)
            items.append(ResourceOptimizationItem(
                id: "opt.system.memory_cache",
                category: .memoryCache,
                title: L10n.t("opt.item.memCacheTitle"),
                subtitle: L10n.t("opt.item.memCacheSub"),
                memoryBytes: displayBytes,
                cpuPercent: 0,
                pids: [],
                processCount: 0,
                appBundlePath: nil,
                bundleIdentifier: nil,
                elapsedSeconds: 0,
                isSafeAuto: true,
                isSelected: true
            ))
        }

        // 2. Leaked Browser Renderer Tabs (Safe auto: killing a single Renderer only reloads that tab, never closes the browser)
        let leakedTabs = processes
            .filter { p in
                p.pid != selfPID
                    && !p.isSystemProtected
                    && isBrowserRendererProcess(name: p.name, path: p.executablePath)
                    && p.effectiveMemoryBytes >= OptimizationThresholds.leakedBrowserTabBytes
            }
            .sorted { $0.effectiveMemoryBytes > $1.effectiveMemoryBytes }

        for tab in leakedTabs.prefix(6) {
            consumedPIDs.insert(tab.pid)
            let browserName = friendlyBrowserName(for: tab)
            let age = formatElapsed(tab.elapsedSeconds)
            items.append(ResourceOptimizationItem(
                id: "opt.browser_tab.\(tab.pid)",
                category: .leakedBrowserTab,
                title: L10n.fmt("opt.item.leakedTabTitle", browserName, Int(tab.pid)),
                subtitle: age.isEmpty
                    ? L10n.t("opt.item.leakedTabSub")
                    : "\(L10n.t("opt.item.leakedTabSub")) · \(L10n.fmt("opt.runningFor", age))",
                memoryBytes: tab.effectiveMemoryBytes,
                cpuPercent: tab.cpuPercent,
                pids: [tab.pid],
                processCount: 1,
                appBundlePath: tab.appBundlePath,
                bundleIdentifier: nil,
                elapsedSeconds: tab.elapsedSeconds,
                isSafeAuto: true,
                isSelected: true
            ))
        }

        // 3. Runaway High-CPU Non-Protected Processes (default unchecked so user verifies before stopping)
        let runawayProcs = processes
            .filter { p in
                p.pid != selfPID
                    && !consumedPIDs.contains(p.pid)
                    && !p.isSystemProtected
                    && p.cpuPercent >= OptimizationThresholds.runawayCPUPercent
                    && (p.bundleIdentifier == nil || p.bundleIdentifier != frontmostBundleID)
            }
            .sorted { $0.cpuPercent > $1.cpuPercent }

        for proc in runawayProcs.prefix(3) {
            consumedPIDs.insert(proc.pid)
            items.append(ResourceOptimizationItem(
                id: "opt.runaway_cpu.\(proc.pid)",
                category: .runawayCPU,
                title: "\(proc.name) (PID \(proc.pid))",
                subtitle: L10n.fmt("opt.item.runawayCPUSub", String(format: "%.0f%%", proc.cpuPercent)),
                memoryBytes: proc.effectiveMemoryBytes,
                cpuPercent: proc.cpuPercent,
                pids: [proc.pid],
                processCount: 1,
                appBundlePath: proc.appBundlePath,
                bundleIdentifier: proc.bundleIdentifier,
                elapsedSeconds: proc.elapsedSeconds,
                isSafeAuto: false,
                isSelected: false
            ))
        }

        // 4. Stale Orphaned Dev Processes (running >= 24h & >= 120MB, default unchecked)
        let staleDevProcs = processes
            .filter { p in
                p.pid != selfPID
                    && !consumedPIDs.contains(p.pid)
                    && isStaleDevCandidate(p)
            }
            .sorted { $0.effectiveMemoryBytes > $1.effectiveMemoryBytes }

        for proc in staleDevProcs.prefix(5) {
            consumedPIDs.insert(proc.pid)
            let label = friendlyDevProcessTitle(for: proc)
            let age = formatElapsed(proc.elapsedSeconds)
            items.append(ResourceOptimizationItem(
                id: "opt.stale_dev.\(proc.pid)",
                category: .staleDevProcess,
                title: "\(label) (PID \(proc.pid))",
                subtitle: L10n.fmt("opt.item.staleDevSub", age),
                memoryBytes: proc.effectiveMemoryBytes,
                cpuPercent: proc.cpuPercent,
                pids: [proc.pid],
                processCount: 1,
                appBundlePath: nil,
                bundleIdentifier: nil,
                elapsedSeconds: proc.elapsedSeconds,
                isSafeAuto: false,
                isSelected: false
            ))
        }

        // 5. Heavy Background Apps & Virtual Machines (Aggregated by enclosing .app; Docker VM merged into Docker Desktop)
        let dockerRunning = processes.contains { p in
            (p.appBundlePath?.lowercased().contains("docker.app") == true)
                || (p.bundleIdentifier?.lowercased() == "com.docker.docker")
                || p.name.lowercased() == "docker"
        }

        struct AppGroupAcc {
            var displayName: String
            var appBundlePath: String?
            var bundleIdentifier: String?
            var totalBytes: Int64 = 0
            var totalCPU: Double = 0
            var pids: [Int32] = []
            var maxElapsed: TimeInterval = 0
            var isVMBacked: Bool = false
        }

        var appGroups: [String: AppGroupAcc] = [:]
        for p in processes {
            guard p.pid != selfPID, !p.isSystemProtected else { continue }
            if p.appBundlePath?.lowercased().contains("/popmac.app") == true { continue }

            // Attribute Apple Virtualization VM XPC to Docker Desktop when Docker is active
            let isAppleVMXPC = p.executablePath.contains("com.apple.Virtualization.VirtualMachine")
                || p.name.contains("Virtualization.VirtualMachine")

            let groupKey: String
            let displayName: String
            let bundlePath: String?
            let bundleID: String?
            let isVM: Bool

            if isAppleVMXPC && dockerRunning {
                groupKey = "app:/Applications/Docker.app"
                displayName = "Docker Desktop"
                bundlePath = "/Applications/Docker.app"
                bundleID = "com.docker.docker"
                isVM = true
            } else if let topBundle = topLevelAppBundle(for: p.executablePath) {
                if topBundle.lowercased().hasPrefix("/system/") { continue }
                if topBundle.lowercased().contains("/popmac.app") { continue }
                groupKey = "app:\(topBundle)"
                let rawAppName = URL(fileURLWithPath: topBundle).deletingPathExtension().lastPathComponent
                displayName = rawAppName.lowercased() == "docker" ? "Docker Desktop" : rawAppName
                bundlePath = topBundle
                bundleID = p.bundleIdentifier
                isVM = rawAppName.lowercased().contains("docker")
                    || rawAppName.lowercased().contains("orbstack")
                    || rawAppName.lowercased().contains("parallels")
                    || rawAppName.lowercased().contains("vmware")
            } else if isAppleVMXPC {
                groupKey = "vm:\(p.pid)"
                displayName = L10n.t("opt.item.vmFallbackName")
                bundlePath = nil
                bundleID = nil
                isVM = true
            } else {
                continue
            }

            // Exclude frontmost active app (except Docker VM which runs headless in background)
            if let front = frontmostBundleID, !front.isEmpty, let bid = bundleID, bid == front, !isVM {
                continue
            }

            var acc = appGroups[groupKey] ?? AppGroupAcc(
                displayName: displayName,
                appBundlePath: bundlePath,
                bundleIdentifier: bundleID,
                isVMBacked: isVM
            )
            acc.totalBytes += p.effectiveMemoryBytes
            acc.totalCPU += p.cpuPercent
            acc.pids.append(p.pid)
            acc.maxElapsed = max(acc.maxElapsed, p.elapsedSeconds)
            if acc.bundleIdentifier == nil, let bid = bundleID {
                acc.bundleIdentifier = bid
            }
            if isVM { acc.isVMBacked = true }
            appGroups[groupKey] = acc
        }

        let heavyApps = appGroups.values
            .filter { group in
                if let front = frontmostBundleID, !front.isEmpty,
                   let bid = group.bundleIdentifier, bid == front, !group.isVMBacked {
                    return false
                }
                return group.totalBytes >= OptimizationThresholds.heavyBackgroundAppBytes
            }
            .sorted { $0.totalBytes > $1.totalBytes }

        for app in heavyApps.prefix(5) {
            let subKey = app.isVMBacked ? "opt.item.heavyVMSub" : "opt.item.heavyAppSub"
            items.append(ResourceOptimizationItem(
                id: "opt.heavy_app.\(app.displayName.lowercased())",
                category: .heavyBackgroundApp,
                title: app.displayName,
                subtitle: L10n.fmt(subKey, app.pids.count),
                memoryBytes: app.totalBytes,
                cpuPercent: app.totalCPU,
                pids: app.pids,
                processCount: app.pids.count,
                appBundlePath: app.appBundlePath,
                bundleIdentifier: app.bundleIdentifier,
                elapsedSeconds: app.maxElapsed,
                isSafeAuto: false,
                isSelected: false
            ))
        }

        items.sort { a, b in
            if a.isSafeAuto != b.isSafeAuto { return a.isSafeAuto }
            if a.category.sortOrder != b.category.sortOrder { return a.category.sortOrder < b.category.sortOrder }
            return a.memoryBytes > b.memoryBytes
        }

        // 6. System-Level Read-Only Health Advisories (never force-kill protected system processes)
        var advisories: [SystemHealthAdvisory] = []
        if telemetry.swapUsedBytes >= OptimizationThresholds.swapWarnBytes {
            let isCritical = telemetry.swapUsedBytes >= OptimizationThresholds.swapCriticalBytes
            advisories.append(SystemHealthAdvisory(
                id: "adv.high_swap",
                severity: isCritical ? .critical : .warning,
                title: L10n.fmt("opt.adv.highSwapTitle", ByteFormatter.memoryString(telemetry.swapUsedBytes)),
                detail: L10n.t("opt.adv.highSwapDetail")
            ))
        }

        let uptimeDays = max(0, Int(uptimeSeconds / 86_400))
        let sysUiBloatBytes = windowServerBytes + loginWindowBytes
        if uptimeDays >= OptimizationThresholds.uptimeWarnDays
            && (sysUiBloatBytes >= OptimizationThresholds.systemProcessBloatBytes || telemetry.swapUsedBytes >= 2 * 1_073_741_824) {
            advisories.append(SystemHealthAdvisory(
                id: "adv.long_uptime_bloat",
                severity: (uptimeDays >= 14 && sysUiBloatBytes >= 2 * 1_073_741_824) ? .critical : .warning,
                title: L10n.fmt("opt.adv.uptimeTitle", uptimeDays),
                detail: L10n.fmt(
                    "opt.adv.uptimeDetail",
                    ByteFormatter.memoryString(windowServerBytes),
                    ByteFormatter.memoryString(loginWindowBytes)
                )
            ))
        }

        return ResourceOptimizationScanReport(
            scannedAt: Date(),
            memoryUsedBytes: telemetry.memoryUsedBytes,
            memoryTotalBytes: telemetry.memoryTotalBytes,
            memoryPercent: telemetry.memoryPercent,
            reclaimableCacheBytes: reclaimableCacheBytes,
            swapUsedBytes: telemetry.swapUsedBytes,
            swapTotalBytes: telemetry.swapTotalBytes,
            memoryPressureLevel: telemetry.memoryPressureLevel,
            uptimeSeconds: uptimeSeconds,
            windowServerBytes: windowServerBytes,
            loginWindowBytes: loginWindowBytes,
            items: items,
            advisories: advisories
        )
    }

    // MARK: - Execution Engine

    func optimize(
        items: [ResourceOptimizationItem],
        beforeTelemetry: TelemetrySnapshot,
        telemetryCollector: LiveTelemetryCollector
    ) async -> ResourceOptimizationOutcome {
        var executedCount = 0
        var failedCount = 0
        var estimatedTargetBytes: Int64 = 0
        var summaryLines: [String] = []

        for item in items {
            switch item.category {
            case .memoryCache:
                let ok = await performSafeMemoryCacheRelief()
                if ok {
                    executedCount += 1
                    estimatedTargetBytes += min(item.memoryBytes, max(128 * 1_048_576, item.memoryBytes / 3))
                    summaryLines.append(item.title)
                } else {
                    failedCount += 1
                }

            case .leakedBrowserTab, .staleDevProcess, .runawayCPU:
                var itemSucceeded = false
                for pid in item.pids {
                    if Self.safeSendSignal(pid: pid, signal: SIGTERM) {
                        itemSucceeded = true
                    }
                }
                if itemSucceeded {
                    executedCount += 1
                    estimatedTargetBytes += item.memoryBytes
                    summaryLines.append("\(item.title) (\(ByteFormatter.memoryString(item.memoryBytes)))")
                } else {
                    failedCount += 1
                }

            case .heavyBackgroundApp:
                let terminated = await MainActor.run {
                    Self.gracefullyQuitApp(bundleIdentifier: item.bundleIdentifier, bundlePath: item.appBundlePath, fallbackPIDs: item.pids)
                }
                if terminated {
                    executedCount += 1
                    estimatedTargetBytes += item.memoryBytes
                    summaryLines.append("\(item.title) (\(ByteFormatter.memoryString(item.memoryBytes)))")
                } else {
                    failedCount += 1
                }
            }
        }

        // Wait briefly for macOS kernel VM subsystem to reclaim freed pages before post-sampling
        try? await Task.sleep(nanoseconds: 850_000_000)

        let afterTelemetry = await telemetryCollector.sample(
            includeTemp: false,
            includeGPU: false,
            includeDisk: false,
            forceDiskCapacity: false,
            includeNetwork: false
        )

        return ResourceOptimizationOutcome(
            completedAt: Date(),
            beforeMemoryPercent: beforeTelemetry.memoryPercent,
            afterMemoryPercent: afterTelemetry.memoryPercent,
            beforeMemoryUsedBytes: beforeTelemetry.memoryUsedBytes,
            afterMemoryUsedBytes: afterTelemetry.memoryUsedBytes,
            beforeSwapBytes: beforeTelemetry.swapUsedBytes,
            afterSwapBytes: afterTelemetry.swapUsedBytes,
            estimatedTargetBytes: estimatedTargetBytes,
            executedCount: executedCount,
            failedCount: failedCount,
            summaryLines: summaryLines
        )
    }

    // MARK: - Low-Level Native Collectors & Safety Helpers

    private func collectNativeProcesses(cpuByPID: [Int32: Double]) -> [RawProcessSnapshot] {
        let estimate = proc_listallpids(nil, 0)
        guard estimate > 0 else { return [] }
        var pids = [Int32](repeating: 0, count: Int(estimate) + 256)
        let capBytes = Int32(pids.count * MemoryLayout<Int32>.stride)
        let count = pids.withUnsafeMutableBytes { proc_listallpids($0.baseAddress, capBytes) }
        guard count > 0 else { return [] }

        let nowEpoch = Date().timeIntervalSince1970
        let runningAppsByPID = Self.runningAppMetadataByPID()
        var pathBuf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        var result: [RawProcessSnapshot] = []
        result.reserveCapacity(Int(count))

        for pid in pids.prefix(min(Int(count), pids.count)) where pid > 0 {
            var info = proc_taskallinfo()
            let size = Int32(MemoryLayout<proc_taskallinfo>.stride)
            guard proc_pidinfo(pid, PROC_PIDTASKALLINFO, 0, &info, size) == size else {
                continue
            }

            let pathBytes = pathBuf.withUnsafeMutableBytes {
                proc_pidpath(pid, $0.baseAddress, UInt32($0.count))
            }
            let path = pathBytes > 0 ? String(cString: pathBuf) : ""
            let bsdName = withUnsafeBytes(of: info.pbsd.pbi_name) { raw in
                String(decoding: raw.prefix(while: { $0 != 0 }), as: UTF8.self)
            }

            let appBundle = ProcessMonitorCollector.findAppBundle(for: path)
            let displayName: String
            if !path.isEmpty {
                displayName = URL(fileURLWithPath: path).lastPathComponent
            } else {
                displayName = bsdName.isEmpty ? "PID \(pid)" : bsdName
            }

            // Read true physical footprint via proc_pid_rusage (matches Activity Monitor MEM column)
            var physFootprint: Int64 = 0
            var rinfo = rusage_info_v4()
            let rrc: Int32 = withUnsafeMutablePointer(to: &rinfo) { ptr in
                ptr.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { _ in
                    proc_pid_rusage(pid, RUSAGE_INFO_V4, UnsafeMutableRawPointer(ptr).assumingMemoryBound(to: rusage_info_t?.self))
                }
            }
            if rrc == 0 {
                physFootprint = Int64(min(rinfo.ri_phys_footprint, UInt64(Int64.max)))
            }
            let resident = Int64(info.ptinfo.pti_resident_size)
            let startSec = TimeInterval(info.pbsd.pbi_start_tvsec)
            let elapsed = startSec > 0 ? max(0, nowEpoch - startSec) : 0
            let isProtected = PathSafetyGuard.isProtectedProcess(pid: pid, name: displayName, path: path)
            let appMeta = runningAppsByPID[pid]

            result.append(RawProcessSnapshot(
                pid: pid,
                ppid: Int32(info.pbsd.pbi_ppid),
                name: displayName,
                executablePath: path,
                appBundlePath: appMeta?.bundleURL ?? appBundle,
                bundleIdentifier: appMeta?.bundleIdentifier,
                physFootprintBytes: physFootprint,
                residentBytes: resident,
                cpuPercent: cpuByPID[pid] ?? 0,
                elapsedSeconds: elapsed,
                isSystemProtected: isProtected
            ))
        }
        return result
    }

    private struct RunningAppMeta {
        let bundleIdentifier: String?
        let bundleURL: String?
    }

    private static func runningAppMetadataByPID() -> [Int32: RunningAppMeta] {
        var map: [Int32: RunningAppMeta] = [:]
        for app in NSWorkspace.shared.runningApplications {
            map[app.processIdentifier] = RunningAppMeta(
                bundleIdentifier: app.bundleIdentifier,
                bundleURL: app.bundleURL?.path
            )
        }
        return map
    }

    nonisolated static func readReclaimableMemoryCacheBytes() -> Int64 {
        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let ps = Int64(pageSize > 0 ? pageSize : 4096)

        var vmStat = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &vmStat) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return 0 }
        let inactive = Int64(vmStat.inactive_count) * ps
        let purgeable = Int64(vmStat.purgeable_count) * ps
        return max(0, inactive + purgeable)
    }

    private func performSafeMemoryCacheRelief() async -> Bool {
        await Task.detached(priority: .utility) {
            // 1. Ask system malloc zones to release free cached pages inside PopMac
            _ = malloc_zone_pressure_relief(nil, 0)

            // 2. Flush user-space DNS cache (safe, non-elevated, instant)
            let dns = Process()
            dns.executableURL = URL(fileURLWithPath: "/usr/bin/dscacheutil")
            dns.arguments = ["-flushcache"]
            dns.standardOutput = FileHandle.nullDevice
            dns.standardError = FileHandle.nullDevice
            try? dns.run()
            dns.waitUntilExit()

            // 3. Only run /usr/sbin/purge if already running elevated (never prompt for password)
            if geteuid() == 0 {
                let purge = Process()
                purge.executableURL = URL(fileURLWithPath: "/usr/sbin/purge")
                purge.standardOutput = FileHandle.nullDevice
                purge.standardError = FileHandle.nullDevice
                try? purge.run()
                purge.waitUntilExit()
            }
            return true
        }.value
    }

    private static func safeSendSignal(pid: Int32, signal: Int32) -> Bool {
        guard pid > 1, pid != ProcessInfo.processInfo.processIdentifier else { return false }
        var pathBuf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let len = pathBuf.withUnsafeMutableBytes {
            proc_pidpath(pid, $0.baseAddress, UInt32($0.count))
        }
        let path = len > 0 ? String(cString: pathBuf) : ""
        let name = path.isEmpty ? "PID \(pid)" : URL(fileURLWithPath: path).lastPathComponent
        if PathSafetyGuard.isProtectedProcess(pid: pid, name: name, path: path) {
            return false
        }
        return kill(pid, signal) == 0
    }

    @MainActor
    private static func gracefullyQuitApp(bundleIdentifier: String?, bundlePath: String?, fallbackPIDs: [Int32]) -> Bool {
        if let bid = bundleIdentifier, !bid.isEmpty {
            let matched = NSRunningApplication.runningApplications(withBundleIdentifier: bid)
            if !matched.isEmpty {
                var anyAccepted = false
                for app in matched {
                    if app.terminate() { anyAccepted = true }
                }
                if anyAccepted { return true }
            }
        }
        if let bundlePath, !bundlePath.isEmpty {
            let normalized = URL(fileURLWithPath: bundlePath).standardizedFileURL.path
            let matched = NSWorkspace.shared.runningApplications.filter {
                $0.bundleURL?.standardizedFileURL.path == normalized
            }
            if !matched.isEmpty {
                var anyAccepted = false
                for app in matched {
                    if app.terminate() { anyAccepted = true }
                }
                if anyAccepted { return true }
            }
        }
        // Fallback for non-NSRunningApplication helpers: send graceful SIGTERM only
        var anyTerminated = false
        for pid in fallbackPIDs {
            if safeSendSignal(pid: pid, signal: SIGTERM) {
                anyTerminated = true
            }
        }
        return anyTerminated
    }

    // MARK: - Classification Helpers (Unit-Testable)

    nonisolated static func isBrowserRendererProcess(name: String, path: String) -> Bool {
        let lowerName = name.lowercased()
        let lowerPath = path.lowercased()

        // Must be a renderer/web-content worker, NEVER the main browser process
        let isRenderer = lowerName.contains("renderer")
            || lowerName.contains("webcontent")
            || lowerPath.contains("helper (renderer)")
            || lowerPath.contains("helper (aperitif renderer)")
            || lowerPath.contains("com.apple.webkit.webcontent")

        guard isRenderer else { return false }

        let knownBrowsers = [
            "google chrome", "microsoft edge", "arc.app", "brave browser",
            "firefox", "opera", "vivaldi", "chromium", "safari", "webkit"
        ]
        return knownBrowsers.contains { lowerPath.contains($0) || lowerName.contains($0) }
    }

    nonisolated static func friendlyBrowserName(for proc: RawProcessSnapshot) -> String {
        let lower = (proc.executablePath + " " + proc.name).lowercased()
        if lower.contains("google chrome") || lower.contains("chrome") { return "Chrome" }
        if lower.contains("microsoft edge") || lower.contains("edge") { return "Edge" }
        if lower.contains("arc.app") || lower.contains("arc helper") { return "Arc" }
        if lower.contains("brave") { return "Brave" }
        if lower.contains("webkit") || lower.contains("safari") { return "Safari" }
        if lower.contains("firefox") { return "Firefox" }
        return proc.name
    }

    nonisolated static func isStaleDevCandidate(_ proc: RawProcessSnapshot) -> Bool {
        guard !proc.isSystemProtected,
              proc.elapsedSeconds >= OptimizationThresholds.staleDevMinElapsed,
              proc.effectiveMemoryBytes >= OptimizationThresholds.staleDevMinBytes else {
            return false
        }
        // Exclude processes inside desktop .app bundles (handled under heavyBackgroundApp)
        if let bundle = topLevelAppBundle(for: proc.executablePath),
           !bundle.isEmpty {
            return false
        }
        let lower = proc.name.lowercased()
        let devRunners: Set<String> = [
            "node", "bun", "deno", "python", "python3", "ruby", "java",
            "esbuild", "vite", "webpack", "next-server", "tsserver", "go", "cargo", "swift-frontend"
        ]
        if devRunners.contains(lower) { return true }
        if lower.hasPrefix("python3.") || lower.hasPrefix("node") { return true }
        return false
    }

    nonisolated static func friendlyDevProcessTitle(for proc: RawProcessSnapshot) -> String {
        let cmd = (proc.commandLine ?? proc.executablePath).lowercased()
        let markers: [(String, String)] = [
            ("vite", "Vite Dev Server"),
            ("next-server", "Next.js Server"),
            ("webpack", "Webpack Dev Server"),
            ("tsserver", "TypeScript Server"),
            ("esbuild", "esbuild"),
            ("nuxt", "Nuxt Dev Server"),
            ("storybook", "Storybook"),
            ("uvicorn", "Uvicorn"),
            ("gunicorn", "Gunicorn"),
            ("oh-my-im", "oh-my-im Worker")
        ]
        for (needle, label) in markers {
            if cmd.contains(needle) { return label }
        }
        return proc.name
    }

    nonisolated static func topLevelAppBundle(for executablePath: String) -> String? {
        guard executablePath.hasPrefix("/") else { return nil }
        guard let range = executablePath.range(of: ".app/", options: .caseInsensitive) else {
            return executablePath.lowercased().hasSuffix(".app") ? executablePath : nil
        }
        return String(executablePath[..<range.upperBound].dropLast())
    }

    nonisolated static func formatElapsed(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds))
        let days = total / 86_400
        let hours = (total % 86_400) / 3600
        let mins = (total % 3600) / 60
        if days > 0 {
            return L10n.fmt("opt.elapsedDaysHours", days, hours)
        } else if hours > 0 {
            return L10n.fmt("opt.elapsedHours", hours)
        } else if mins > 0 {
            return L10n.fmt("opt.elapsedMins", mins)
        }
        return ""
    }

    private static func readCommandLines(for pids: [Int32]) -> [Int32: String] {
        guard !pids.isEmpty else { return [:] }
        let pidList = pids.map(String.init).joined(separator: ",")
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/ps")
        proc.arguments = ["-p", pidList, "-o", "pid=,command="]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = FileHandle.nullDevice
        do {
            try proc.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            proc.waitUntilExit()
            let text = String(decoding: data, as: UTF8.self)
            var out: [Int32: String] = [:]
            for line in text.components(separatedBy: .newlines) {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { continue }
                let parts = trimmed.split(maxSplits: 1, omittingEmptySubsequences: true, whereSeparator: { $0 == " " || $0 == "\t" })
                if parts.count == 2, let pid = Int32(parts[0]) {
                    out[pid] = String(parts[1])
                }
            }
            return out
        } catch {
            return [:]
        }
    }
}
