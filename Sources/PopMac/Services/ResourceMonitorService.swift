import AppKit
import Darwin
import Foundation
import IOKit
import IOKit.hidsystem

// MARK: - Apple Silicon CPU Temperature Reader (IOKit HID)

final class AppleSiliconTempReader: @unchecked Sendable {
    static let shared = AppleSiliconTempReader()

    #if arch(arm64)
    private typealias CreateClient = @convention(c) (CFAllocator?) -> Unmanaged<IOHIDEventSystemClient>?
    private typealias CopyEvent = @convention(c) (IOHIDServiceClient, UInt32, UnsafeRawPointer?, UInt32) -> Unmanaged<AnyObject>?
    private typealias ReadValue = @convention(c) (AnyObject, UInt32) -> Double

    private let lock = NSLock()
    private let framework = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY | RTLD_LOCAL)
    private var client: IOHIDEventSystemClient?
    private var sensors: [IOHIDServiceClient] = []
    private var copyEvent: CopyEvent?
    private var readValue: ReadValue?

    private init() {
        guard let framework,
              let create = dlsym(framework, "IOHIDEventSystemClientCreate"),
              let copy = dlsym(framework, "IOHIDServiceClientCopyEvent"),
              let value = dlsym(framework, "IOHIDEventGetFloatValue"),
              let client = unsafeBitCast(create, to: CreateClient.self)(nil)?.takeRetainedValue(),
              let services = IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] else { return }

        var die: [IOHIDServiceClient] = []
        var clusters: [IOHIDServiceClient] = []
        for service in services {
            guard IOHIDServiceClientConformsTo(service, 0xff00, 5) != 0,
                  IOHIDServiceClientCopyProperty(service, "Built-In" as CFString) as? Bool == true,
                  let name = IOHIDServiceClientCopyProperty(service, "Product" as CFString) as? String else { continue }
            if name.hasPrefix("PMU tdie") || name.hasPrefix("PMU2 tdie") {
                die.append(service)
            } else if name.hasPrefix("pACC MTR Temp") || name.hasPrefix("eACC MTR Temp") {
                clusters.append(service)
            }
        }
        guard !die.isEmpty || !clusters.isEmpty else { return }
        self.client = client
        // Cap to at most 4 representative die sensors so reading temperature stays sub-millisecond
        let chosen = die.isEmpty ? clusters : die
        self.sensors = Array(chosen.prefix(4))
        self.copyEvent = unsafeBitCast(copy, to: CopyEvent.self)
        self.readValue = unsafeBitCast(value, to: ReadValue.self)
    }

    deinit {
        if let framework { dlclose(framework) }
    }

    private var lastTempValue: Double?
    private var lastReadUptime: TimeInterval = 0

    func readCelsius() -> Double? {
        guard let copyEvent, let readValue else { return nil }
        lock.lock()
        defer { lock.unlock() }
        let now = ProcessInfo.processInfo.systemUptime
        if let cached = lastTempValue, now - lastReadUptime < 1.8 {
            return cached
        }
        let tempEvent: UInt32 = 15
        var sum = 0.0
        var count = 0
        for sensor in sensors {
            guard let event = copyEvent(sensor, tempEvent, nil, 0)?.takeRetainedValue() else { continue }
            let val = readValue(event, tempEvent << 16)
            guard val.isFinite, (5...130).contains(val) else { continue }
            sum += val
            count += 1
        }
        let result = count == 0 ? nil : sum / Double(count)
        lastTempValue = result
        lastReadUptime = now
        return result
    }
    #else
    private init() {}
    func readCelsius() -> Double? { nil }
    #endif
}

// MARK: - Live System Telemetry Engine

actor LiveTelemetryCollector {
    private struct CoreTicks {
        var user: UInt64
        var system: UInt64
        var idle: UInt64
        var nice: UInt64
    }

    private var prevCoreTicks: [CoreTicks] = []
    private var prevDiskReadBytes: UInt64 = 0
    private var prevDiskWriteBytes: UInt64 = 0
    private var prevDiskTime: TimeInterval?

    private var prevNetInBytes: UInt64 = 0
    private var prevNetOutBytes: UInt64 = 0
    private var prevNetTime: TimeInterval?

    private var cachedSnapshot = TelemetrySnapshot()
    private var lastDiskCapacitySampleAt: TimeInterval = 0

    private let totalMemoryBytes = Int64(ProcessInfo.processInfo.physicalMemory)
    private let efficiencyCoreCount: Int = LiveTelemetryCollector.readSysctlInt("hw.perflevel1.physicalcpu")
    private let performanceCoreCount: Int = LiveTelemetryCollector.readSysctlInt("hw.perflevel0.physicalcpu")

    private static func readSysctlInt(_ name: String) -> Int {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        if sysctlbyname(name, &value, &size, nil, 0) == 0, value > 0 {
            return Int(value)
        }
        return 0
    }

    func sample(
        includeTemp: Bool = true,
        includeGPU: Bool = true,
        includeDisk: Bool = true,
        forceDiskCapacity: Bool = false,
        includeNetwork: Bool = true
    ) -> TelemetrySnapshot {
        var snap = cachedSnapshot
        snap.memoryTotalBytes = totalMemoryBytes

        // 1. CPU (total + user/system + per-core + Apple Silicon E/P split)
        let cpu = sampleCPU()
        snap.cpuTotalPercent = cpu.total
        snap.cpuUserPercent = cpu.user
        snap.cpuSystemPercent = cpu.system
        snap.cpuPerCore = cpu.perCore
        snap.cpuEfficiencyCoreCount = efficiencyCoreCount
        snap.cpuPerformanceCoreCount = performanceCoreCount
        if includeTemp {
            snap.cpuTemperature = AppleSiliconTempReader.shared.readCelsius()
        }

        // 2. GPU (IOAccelerator) — skipped when not on Resource Monitor and not shown in Menu Bar
        if includeGPU {
            let gpu = sampleGPU()
            snap.gpuModel = gpu.model
            snap.gpuCoreCount = gpu.coreCount
            snap.gpuDevicePercent = gpu.devicePercent
            snap.gpuRendererPercent = gpu.rendererPercent
            snap.gpuTilerPercent = gpu.tilerPercent
            snap.gpuInUseMemoryBytes = gpu.inUseMemory
            snap.gpuAllocMemoryBytes = gpu.allocMemory
            snap.gpuAvailable = gpu.available
        }

        // 3. Memory + Swap + Pressure
        let mem = sampleMemory()
        snap.memoryUsedBytes = mem.used
        snap.memoryActiveBytes = mem.active
        snap.memoryWiredBytes = mem.wired
        snap.memoryCompressedBytes = mem.compressed
        snap.memoryFreeBytes = max(0, totalMemoryBytes - mem.used)
        snap.swapUsedBytes = mem.swapUsed
        snap.swapTotalBytes = mem.swapTotal
        snap.memoryPressureLevel = mem.pressureLevel

        // 4. Disk capacity (cached 10s unless forced) + Real-Time Disk I/O throughput (sampled every tick)
        let nowUptime = ProcessInfo.processInfo.systemUptime
        // 4. Disk capacity + I/O
        if forceDiskCapacity || snap.diskTotalBytes == 0 || (includeDisk && nowUptime - lastDiskCapacitySampleAt >= 10.0) {
            let cap = Self.readDiskCapacity()
            snap.diskTotalBytes = cap.total
            snap.diskAvailableBytes = cap.available
            snap.diskUsedBytes = cap.used
            lastDiskCapacitySampleAt = nowUptime
        }
        if includeDisk {
            let io = sampleDiskIO()
            snap.diskReadMBps = io.readMBps
            snap.diskWriteMBps = io.writeMBps
        }

        // 5. Network throughput
        if includeNetwork {
            let net = sampleNetwork()
            snap.netDownBps = net.downBps
            snap.netUpBps = net.upBps
            snap.activeInterface = net.interfaceName
        }

        cachedSnapshot = snap
        return snap
    }

    // MARK: CPU via host_processor_info

    private func sampleCPU() -> (total: Double, user: Double, system: Double, perCore: [Double]) {
        var numCPUs: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var numCPUInfo: mach_msg_type_number_t = 0

        let kr = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &numCPUs,
            &cpuInfo,
            &numCPUInfo
        )
        guard kr == KERN_SUCCESS, let info = cpuInfo, numCPUs > 0 else {
            return (0, 0, 0, [])
        }
        defer {
            let size = vm_size_t(numCPUInfo) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), size)
        }

        let coreCount = Int(numCPUs)
        var current: [CoreTicks] = []
        current.reserveCapacity(coreCount)

        for i in 0..<coreCount {
            let base = Int(CPU_STATE_MAX) * i
            let u = UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_USER)]))
            let s = UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_SYSTEM)]))
            let id = UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_IDLE)]))
            let n = UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_NICE)]))
            current.append(CoreTicks(user: u, system: s, idle: id, nice: n))
        }

        defer { prevCoreTicks = current }
        guard prevCoreTicks.count == coreCount else {
            return (0, 0, 0, Array(repeating: 0, count: coreCount))
        }

        var sumUser: UInt64 = 0
        var sumSys: UInt64 = 0
        var sumTotal: UInt64 = 0
        var perCore: [Double] = []
        perCore.reserveCapacity(coreCount)

        for i in 0..<coreCount {
            let du = current[i].user &- prevCoreTicks[i].user
            let ds = current[i].system &- prevCoreTicks[i].system
            let dn = current[i].nice &- prevCoreTicks[i].nice
            let di = current[i].idle &- prevCoreTicks[i].idle
            let dBusy = du &+ ds &+ dn
            let dTot = dBusy &+ di
            sumUser &+= (du &+ dn)
            sumSys &+= ds
            sumTotal &+= dTot
            let pct = dTot > 0 ? min(100, max(0, Double(dBusy) / Double(dTot) * 100)) : 0
            perCore.append(pct)
        }

        guard sumTotal > 0 else { return (0, 0, 0, perCore) }
        let userPct = min(100, Double(sumUser) / Double(sumTotal) * 100)
        let sysPct = min(100, Double(sumSys) / Double(sumTotal) * 100)
        let totalPct = min(100, userPct + sysPct)
        return (totalPct, userPct, sysPct, perCore)
    }

    // MARK: GPU via IOKit IOAccelerator

    private func sampleGPU() -> (
        model: String,
        coreCount: Int,
        devicePercent: Double,
        rendererPercent: Double,
        tilerPercent: Double,
        inUseMemory: Int64,
        allocMemory: Int64,
        available: Bool
    ) {
        var iterator: io_iterator_t = 0
        guard let matching = IOServiceMatching("IOAccelerator") else {
            return ("GPU", 0, 0, 0, 0, 0, 0, false)
        }
        let kr = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        guard kr == KERN_SUCCESS else {
            return ("GPU", 0, 0, 0, 0, 0, 0, false)
        }
        defer { IOObjectRelease(iterator) }

        var model = "Apple GPU"
        var coreCount = 0
        var devicePct: Double = 0
        var rendererPct: Double = 0
        var tilerPct: Double = 0
        var inUseMem: Int64 = 0
        var allocMem: Int64 = 0
        var found = false

        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }
            var propsRef: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(service, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
                  let dict = propsRef?.takeRetainedValue() as? [String: Any] else {
                continue
            }
            if let m = dict["model"] as? String, !m.isEmpty {
                model = m
            }
            if let cores = (dict["gpu-core-count"] as? NSNumber)?.intValue, cores > 0 {
                coreCount = cores
            }
            if let stats = dict["PerformanceStatistics"] as? [String: Any] {
                let d = (stats["Device Utilization %"] as? NSNumber)?.doubleValue
                    ?? (stats["GPU Activity(%)"] as? NSNumber)?.doubleValue
                    ?? 0
                let r = (stats["Renderer Utilization %"] as? NSNumber)?.doubleValue ?? d
                let t = (stats["Tiler Utilization %"] as? NSNumber)?.doubleValue ?? 0
                let used = (stats["In use system memory"] as? NSNumber)?.int64Value
                    ?? (stats["vramUsedBytes"] as? NSNumber)?.int64Value ?? 0
                let alloc = (stats["Alloc system memory"] as? NSNumber)?.int64Value ?? 0

                if !found || d >= devicePct {
                    devicePct = min(100, max(0, d))
                    rendererPct = min(100, max(0, r))
                    tilerPct = min(100, max(0, t))
                    inUseMem = max(0, used)
                    allocMem = max(0, alloc)
                    found = true
                }
            }
        }
        return (model, coreCount, devicePct, rendererPct, tilerPct, inUseMem, allocMem, found)
    }

    // MARK: Memory + Swap + Pressure

    private func sampleMemory() -> (
        used: Int64,
        active: Int64,
        wired: Int64,
        compressed: Int64,
        swapUsed: Int64,
        swapTotal: Int64,
        pressureLevel: Int
    ) {
        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        )
        let kr = withUnsafeMutablePointer(to: &vmStats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        let pageSize = Int64(vm_kernel_page_size)
        var active: Int64 = 0
        var wired: Int64 = 0
        var compressed: Int64 = 0
        var used: Int64 = 0
        if kr == KERN_SUCCESS {
            active = Int64(vmStats.active_count) * pageSize
            wired = Int64(vmStats.wire_count) * pageSize
            compressed = Int64(vmStats.compressor_page_count) * pageSize
            used = active + wired + compressed
        }

        // Swap usage via sysctlbyname("vm.swapusage")
        var swap = xsw_usage()
        var swapSize = MemoryLayout<xsw_usage>.stride
        var swapUsed: Int64 = 0
        var swapTotal: Int64 = 0
        if sysctlbyname("vm.swapusage", &swap, &swapSize, nil, 0) == 0 {
            swapUsed = Int64(swap.xsu_used)
            swapTotal = Int64(swap.xsu_total)
        }

        // Memory pressure level
        var pressure: Int32 = 1
        var pSize = MemoryLayout<Int32>.stride
        _ = sysctlbyname("kern.memorystatus_vm_pressure_level", &pressure, &pSize, nil, 0)

        return (used, active, wired, compressed, swapUsed, swapTotal, Int(pressure))
    }

    // MARK: Disk Capacity + Real-Time I/O via IOBlockStorageDriver

    nonisolated static func readDiskCapacity() -> (total: Int64, available: Int64, used: Int64) {
        var totalCap: Int64 = 0
        var availCap: Int64 = 0
        let url = URL(fileURLWithPath: NSHomeDirectory())
        if let vals = try? url.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ]) {
            totalCap = Int64(vals.volumeTotalCapacity ?? 0)
            let important = vals.volumeAvailableCapacityForImportantUsage ?? 0
            availCap = important > 0 ? important : Int64(vals.volumeAvailableCapacity ?? 0)
        }
        return (totalCap, availCap, max(0, totalCap - availCap))
    }

    private func sampleDiskIO() -> (readMBps: Double, writeMBps: Double) {
        var readBytes: UInt64 = 0
        var writeBytes: UInt64 = 0
        var iterator: io_iterator_t = 0
        if let matching = IOServiceMatching("IOBlockStorageDriver"),
           IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS {
            defer { IOObjectRelease(iterator) }
            var service = IOIteratorNext(iterator)
            while service != 0 {
                defer {
                    IOObjectRelease(service)
                    service = IOIteratorNext(iterator)
                }
                var propsRef: Unmanaged<CFMutableDictionary>?
                if IORegistryEntryCreateCFProperties(service, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
                   let dict = propsRef?.takeRetainedValue() as? [String: Any],
                   let stats = dict["Statistics"] as? [String: Any] {
                    if let r = (stats["Bytes (Read)"] as? NSNumber)?.uint64Value { readBytes &+= r }
                    if let w = (stats["Bytes (Write)"] as? NSNumber)?.uint64Value { writeBytes &+= w }
                }
            }
        }

        let now = ProcessInfo.processInfo.systemUptime
        var readMBps: Double = 0
        var writeMBps: Double = 0
        if let lastTime = prevDiskTime, now > lastTime {
            let dt = now - lastTime
            if readBytes >= prevDiskReadBytes {
                readMBps = Double(readBytes - prevDiskReadBytes) / dt / (1024 * 1024)
            }
            if writeBytes >= prevDiskWriteBytes {
                writeMBps = Double(writeBytes - prevDiskWriteBytes) / dt / (1024 * 1024)
            }
        }
        prevDiskReadBytes = readBytes
        prevDiskWriteBytes = writeBytes
        prevDiskTime = now

        return (max(0, readMBps), max(0, writeMBps))
    }

    // MARK: Network Throughput via getifaddrs

    private func sampleNetwork() -> (downBps: Double, upBps: Double, interfaceName: String) {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else {
            return (0, 0, "en0")
        }
        defer { freeifaddrs(ifaddr) }

        var totalIn: UInt64 = 0
        var totalOut: UInt64 = 0
        var primaryIf = "en0"
        var maxIfBytes: UInt64 = 0

        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0
            let isRunning = (flags & IFF_RUNNING) != 0
            let isLoopback = (flags & IFF_LOOPBACK) != 0
            if isUp && isRunning && !isLoopback,
               let addr = current.pointee.ifa_addr,
               addr.pointee.sa_family == UInt8(AF_LINK),
               let dataPtr = current.pointee.ifa_data {
                let name = String(cString: current.pointee.ifa_name)
                // Sum physical ethernet/wifi interfaces (en*) to avoid double counting virtual bridges/tunnels
                if name.hasPrefix("en") {
                    let data = dataPtr.assumingMemoryBound(to: if_data.self).pointee
                    let ib = UInt64(data.ifi_ibytes)
                    let ob = UInt64(data.ifi_obytes)
                    totalIn &+= ib
                    totalOut &+= ob
                    if ib + ob > maxIfBytes {
                        maxIfBytes = ib + ob
                        primaryIf = name
                    }
                }
            }
            ptr = current.pointee.ifa_next
        }

        let now = ProcessInfo.processInfo.systemUptime
        var downBps: Double = 0
        var upBps: Double = 0
        if let lastTime = prevNetTime, now > lastTime {
            let dt = now - lastTime
            if totalIn >= prevNetInBytes {
                downBps = Double(totalIn - prevNetInBytes) / dt
            }
            if totalOut >= prevNetOutBytes {
                upBps = Double(totalOut - prevNetOutBytes) / dt
            }
        }
        prevNetInBytes = totalIn
        prevNetOutBytes = totalOut
        prevNetTime = now

        return (max(0, downBps), max(0, upBps), primaryIf)
    }
}

// MARK: - Live Process Monitor (libproc)

actor ProcessMonitorCollector {
    private struct ProcReading {
        let pid: Int32
        let startSec: UInt64
        let startUsec: UInt64
        let cpuTicks: UInt64
        let sampledAt: UInt64
        var key: String { "\(pid):\(startSec):\(startUsec)" }
    }

    private var prevReadings: [String: ProcReading] = [:]
    private let nsPerTick: Double = {
        var tb = mach_timebase_info_data_t()
        guard mach_timebase_info(&tb) == KERN_SUCCESS, tb.denom > 0 else { return 1.0 }
        return Double(tb.numer) / Double(tb.denom)
    }()

    func sampleProcesses() -> [ProcessItem] {
        let estimate = proc_listallpids(nil, 0)
        guard estimate > 0 else { return [] }
        var pids = [Int32](repeating: 0, count: Int(estimate) + 256)
        let capBytes = Int32(pids.count * MemoryLayout<Int32>.stride)
        let count = pids.withUnsafeMutableBytes { proc_listallpids($0.baseAddress, capBytes) }
        guard count > 0 else { return [] }

        let nowNs = DispatchTime.now().uptimeNanoseconds
        let cpuCores = max(1, ProcessInfo.processInfo.activeProcessorCount)
        var nextPrev: [String: ProcReading] = [:]
        var nextMeta: [String: CachedProcMeta] = [:]
        nextPrev.reserveCapacity(Int(count))
        nextMeta.reserveCapacity(Int(count))
        var items: [ProcessItem] = []
        items.reserveCapacity(Int(count))

        // Reuse ONE single path buffer across all PIDs instead of allocating 4KB × 500 per sample
        var pathBuf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))

        for pid in pids.prefix(min(Int(count), pids.count)) where pid > 0 {
            var info = proc_taskallinfo()
            let size = Int32(MemoryLayout<proc_taskallinfo>.stride)
            guard proc_pidinfo(pid, PROC_PIDTASKALLINFO, 0, &info, size) == size else {
                continue
            }

            let ticks = info.ptinfo.pti_total_user &+ info.ptinfo.pti_total_system
            let reading = ProcReading(
                pid: pid,
                startSec: info.pbsd.pbi_start_tvsec,
                startUsec: info.pbsd.pbi_start_tvusec,
                cpuTicks: ticks,
                sampledAt: nowNs
            )
            let key = reading.key
            nextPrev[key] = reading

            let meta: CachedProcMeta
            if let cached = staticMetaCache[key] {
                meta = cached
            } else {
                let pathBytes = pathBuf.withUnsafeMutableBytes {
                    proc_pidpath(pid, $0.baseAddress, UInt32($0.count))
                }
                let path = pathBytes > 0 ? String(cString: pathBuf) : ""
                let bsdName = withUnsafeBytes(of: info.pbsd.pbi_name) { raw in
                    String(decoding: raw.prefix(while: { $0 != 0 }), as: UTF8.self)
                }
                let appBundle = Self.findAppBundle(for: path)
                let displayName: String
                if let bundle = appBundle {
                    displayName = URL(fileURLWithPath: bundle).deletingPathExtension().lastPathComponent
                } else if !path.isEmpty {
                    displayName = URL(fileURLWithPath: path).lastPathComponent
                } else {
                    displayName = bsdName.isEmpty ? "PID \(pid)" : bsdName
                }
                let isProtected = PathSafetyGuard.isProtectedProcess(pid: pid, name: displayName, path: path)
                meta = CachedProcMeta(
                    path: path,
                    appBundle: appBundle,
                    displayName: displayName,
                    isProtected: isProtected
                )
            }
            nextMeta[key] = meta

            var cpuPct: Double = 0
            if let old = prevReadings[key], nowNs > old.sampledAt, ticks >= old.cpuTicks {
                let elapsed = Double(nowNs - old.sampledAt)
                let cpuNs = Double(ticks - old.cpuTicks) * nsPerTick
                cpuPct = min(Double(cpuCores) * 100.0, max(0, (cpuNs / elapsed) * 100.0))
            }

            let memBytes = Int64(info.ptinfo.pti_resident_size)

            items.append(ProcessItem(
                pid: pid,
                name: meta.displayName,
                executablePath: meta.path,
                appBundlePath: meta.appBundle,
                cpuPercent: cpuPct,
                memoryBytes: memBytes,
                isSystemProtected: meta.isProtected
            ))
        }

        prevReadings = nextPrev
        staticMetaCache = nextMeta
        return items
    }

    private struct CachedProcMeta {
        let path: String
        let appBundle: String?
        let displayName: String
        let isProtected: Bool
    }
    private var staticMetaCache: [String: CachedProcMeta] = [:]

    static func findAppBundle(for executablePath: String) -> String? {
        guard executablePath.hasPrefix("/") else { return nil }
        if let range = executablePath.range(of: ".app/", options: .caseInsensitive) {
            return String(executablePath[..<range.upperBound].dropLast())
        }
        if executablePath.lowercased().hasSuffix(".app") {
            return executablePath
        }
        return nil
    }

    static func terminateProcess(pid: Int32, name: String, path: String, force: Bool = false) -> Result<Void, Error> {
        if PathSafetyGuard.isProtectedProcess(pid: pid, name: name, path: path) {
            return .failure(NSError(
                domain: "PopMac.Process",
                code: 403,
                userInfo: [NSLocalizedDescriptionKey: "Protected system process \(name) (PID \(pid)) cannot be terminated."]
            ))
        }
        let sig = force ? SIGKILL : SIGTERM
        if kill(pid, sig) == 0 {
            return .success(())
        }
        let errMsg = String(cString: strerror(errno))
        return .failure(NSError(
            domain: "PopMac.Process",
            code: Int(errno),
            userInfo: [NSLocalizedDescriptionKey: "Failed to terminate \(name) (PID \(pid)): \(errMsg)"]
        ))
    }

    // MARK: - Deep Single-Process Inspection (for Double-Click Process Inspector)

    static func inspectProcess(pid: Int32, executablePath: String, appBundlePath: String?) async -> ProcessInspectionDetail {
        await Task.detached(priority: .userInitiated) {
            // 1. Kernel thread count & working directory (zero-spawn)
            var threadCount = 0
            var taskInfo = proc_taskinfo()
            let taskSize = MemoryLayout<proc_taskinfo>.stride
            if proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &taskInfo, Int32(taskSize)) == taskSize {
                threadCount = Int(taskInfo.pti_threadnum)
            }

            var cwd = ""
            var vnodeInfo = proc_vnodepathinfo()
            let vnodeSize = MemoryLayout<proc_vnodepathinfo>.stride
            if proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &vnodeInfo, Int32(vnodeSize)) == vnodeSize {
                cwd = withUnsafePointer(to: &vnodeInfo.pvi_cdir.vip_path) { ptr in
                    ptr.withMemoryRebound(to: CChar.self, capacity: Int(MAXPATHLEN)) {
                        String(cString: $0)
                    }
                }
            }

            // 2. ps metadata (ppid, user, etime, time, command)
            var ppid: Int32 = 0
            var user = ""
            var elapsedTime = ""
            var cpuTime = ""
            var commandLine = executablePath

            let psOut = runQuickReadCommand("/bin/ps", args: ["-p", "\(pid)", "-o", "ppid=,user=,etime=,time=,command="])
            let trimmedPS = psOut.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedPS.isEmpty {
                // Split first 4 whitespace tokens, remainder is full command line
                let scalars = Array(trimmedPS)
                var idx = 0
                var tokens: [String] = []
                while idx < scalars.count && tokens.count < 4 {
                    while idx < scalars.count && scalars[idx].isWhitespace { idx += 1 }
                    let start = idx
                    while idx < scalars.count && !scalars[idx].isWhitespace { idx += 1 }
                    if start < idx {
                        tokens.append(String(scalars[start..<idx]))
                    }
                }
                while idx < scalars.count && scalars[idx].isWhitespace { idx += 1 }
                let cmdRemainder = idx < scalars.count ? String(scalars[idx...]) : ""
                if tokens.count >= 4 {
                    ppid = Int32(tokens[0]) ?? 0
                    user = tokens[1]
                    elapsedTime = tokens[2]
                    cpuTime = tokens[3]
                    if !cmdRemainder.isEmpty { commandLine = cmdRemainder }
                }
            }

            var parentName = ""
            if ppid > 0 {
                let pOut = runQuickReadCommand("/bin/ps", args: ["-p", "\(ppid)", "-o", "comm="])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                parentName = URL(fileURLWithPath: pOut).lastPathComponent
            }

            // 3. Code signature inspection on enclosing .app or binary
            var codeSignSummary = ""
            var isSigned = false
            var isAppleSigned = false
            let signTarget = appBundlePath ?? (executablePath.isEmpty ? nil : executablePath)
            if let target = signTarget, FileManager.default.fileExists(atPath: target) {
                let csOut = runQuickReadCommand("/usr/bin/codesign", args: ["-dv", target], captureStderr: true)
                var authority: String?
                var teamID: String?
                var identifier: String?
                for line in csOut.components(separatedBy: .newlines) {
                    if line.hasPrefix("Authority="), authority == nil {
                        authority = String(line.dropFirst("Authority=".count))
                    } else if line.hasPrefix("TeamIdentifier=") {
                        let val = String(line.dropFirst("TeamIdentifier=".count))
                        if val != "not set" { teamID = val }
                    } else if line.hasPrefix("Identifier=") {
                        identifier = String(line.dropFirst("Identifier=".count))
                    }
                }
                if let auth = authority {
                    isSigned = true
                    isAppleSigned = auth.contains("Apple") || auth.contains("Software Signing")
                    codeSignSummary = teamID != nil ? "\(auth) (\(teamID!))" : auth
                } else if csOut.contains("Signature=adhoc") {
                    isSigned = true
                    codeSignSummary = identifier != nil ? "Ad-hoc (\(identifier!))" : "Ad-hoc"
                } else {
                    codeSignSummary = "Unsigned"
                }
            }

            // 4. Open sockets & open files via single lsof invocation
            var sockets: [ProcessSocketInfo] = []
            var seenSockets = Set<String>()
            var openFiles: [String] = []
            var seenFiles = Set<String>()
            var totalOpenFDCount = 0

            let lsofOut = runQuickReadCommand("/usr/sbin/lsof", args: ["-nP", "-p", "\(pid)"])
            for (lineIdx, rawLine) in lsofOut.components(separatedBy: .newlines).enumerated() {
                if lineIdx == 0 || rawLine.isEmpty { continue }
                let cols = rawLine.split(maxSplits: 8, omittingEmptySubsequences: true, whereSeparator: { $0 == " " || $0 == "\t" })
                guard cols.count >= 9 else { continue }
                let fd = String(cols[3])
                let type = String(cols[4])
                let name = String(cols[8])
                if fd.first?.isNumber == true {
                    totalOpenFDCount += 1
                }
                if type == "IPv4" || type == "IPv6" {
                    let proto = cols.count >= 8 ? String(cols[7]) : "TCP"
                    var address = name
                    var state = proto == "UDP" ? "UDP" : "OPEN"
                    if let parenRange = name.range(of: " ("), name.hasSuffix(")") {
                        address = String(name[..<parenRange.lowerBound])
                        state = String(name[parenRange.upperBound..<name.index(before: name.endIndex)])
                    }
                    let exposed = address.hasPrefix("*:") || address.hasPrefix("0.0.0.0:") || address.hasPrefix("[::]:")
                    let key = "\(proto)|\(address)|\(state)"
                    if seenSockets.insert(key).inserted {
                        sockets.append(ProcessSocketInfo(
                            id: key,
                            proto: proto,
                            address: address,
                            state: state,
                            isExposedAllInterfaces: exposed
                        ))
                    }
                } else if (type == "REG" || type == "DIR" || type == "VREG"), name.hasPrefix("/") {
                    if seenFiles.insert(name).inserted && openFiles.count < 200 {
                        openFiles.append(name)
                    }
                }
            }
            // Sort LISTEN sockets to the top
            sockets.sort { a, b in
                if (a.state == "LISTEN") != (b.state == "LISTEN") { return a.state == "LISTEN" }
                return a.address < b.address
            }

            return ProcessInspectionDetail(
                pid: pid,
                ppid: ppid,
                parentName: parentName,
                user: user,
                elapsedTime: elapsedTime,
                cpuTime: cpuTime,
                threadCount: threadCount,
                workingDirectory: cwd,
                commandLine: commandLine,
                codeSignSummary: codeSignSummary,
                isSigned: isSigned,
                isAppleSigned: isAppleSigned,
                totalOpenFDCount: totalOpenFDCount,
                sockets: sockets,
                openFiles: openFiles
            )
        }.value
    }

    private static func runQuickReadCommand(_ launchPath: String, args: [String], captureStderr: Bool = false) -> String {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: launchPath)
        proc.arguments = args
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = captureStderr ? pipe : FileHandle.nullDevice
        do {
            try proc.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            proc.waitUntilExit()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            return ""
        }
    }
}

// MARK: - Per-Process Disk I/O Monitor (Native proc_pid_rusage, Zero-Spawn)

actor DiskIOMonitorCollector {
    private struct DiskSample {
        let readBytes: UInt64
        let writeBytes: UInt64
        let uptime: TimeInterval
    }

    private struct CachedMeta {
        let path: String
        let appBundle: String?
        let name: String
        let isProtected: Bool
    }

    private var prevSamples: [Int32: DiskSample] = [:]
    private var metaCache: [Int32: CachedMeta] = [:]

    func sampleDiskIO() -> [ProcessDiskIOItem] {
        let estimate = proc_listallpids(nil, 0)
        guard estimate > 0 else { return [] }
        var pids = [Int32](repeating: 0, count: Int(estimate) + 256)
        let capBytes = Int32(pids.count * MemoryLayout<Int32>.stride)
        let count = pids.withUnsafeMutableBytes { proc_listallpids($0.baseAddress, capBytes) }
        guard count > 0 else { return [] }

        let now = ProcessInfo.processInfo.systemUptime
        var nextSamples: [Int32: DiskSample] = [:]
        var nextMeta: [Int32: CachedMeta] = [:]
        var items: [ProcessDiskIOItem] = []
        var pathBuf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))

        for pid in pids.prefix(min(Int(count), pids.count)) where pid > 0 {
            var rinfo = rusage_info_v4()
            let rc: Int32 = withUnsafeMutablePointer(to: &rinfo) { ptr in
                ptr.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { _ in
                    proc_pid_rusage(pid, RUSAGE_INFO_V4, UnsafeMutableRawPointer(ptr).assumingMemoryBound(to: rusage_info_t?.self))
                }
            }
            guard rc == 0 else { continue }

            let readBytes = rinfo.ri_diskio_bytesread
            let writeBytes = rinfo.ri_diskio_byteswritten
            if readBytes == 0 && writeBytes == 0 { continue }

            nextSamples[pid] = DiskSample(readBytes: readBytes, writeBytes: writeBytes, uptime: now)

            var readBps: Double = 0
            var writeBps: Double = 0
            if let prev = prevSamples[pid], now > prev.uptime {
                let dt = now - prev.uptime
                if readBytes >= prev.readBytes {
                    readBps = Double(readBytes - prev.readBytes) / dt
                }
                if writeBytes >= prev.writeBytes {
                    writeBps = Double(writeBytes - prev.writeBytes) / dt
                }
            }

            let meta: CachedMeta
            if let cached = metaCache[pid] {
                meta = cached
            } else {
                let pathLen = pathBuf.withUnsafeMutableBytes {
                    proc_pidpath(pid, $0.baseAddress, UInt32($0.count))
                }
                let path = pathLen > 0 ? String(cString: pathBuf) : ""
                let bundle = ProcessMonitorCollector.findAppBundle(for: path)
                let displayName: String
                if let bundle {
                    displayName = URL(fileURLWithPath: bundle).deletingPathExtension().lastPathComponent
                } else if !path.isEmpty {
                    displayName = URL(fileURLWithPath: path).lastPathComponent
                } else {
                    var bsd = proc_bsdinfo()
                    let sz = Int32(MemoryLayout<proc_bsdinfo>.stride)
                    if proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &bsd, sz) == sz {
                        let bsdName = withUnsafeBytes(of: bsd.pbi_name) { raw in
                            String(decoding: raw.prefix(while: { $0 != 0 }), as: UTF8.self)
                        }
                        displayName = bsdName.isEmpty ? "PID \(pid)" : bsdName
                    } else {
                        displayName = "PID \(pid)"
                    }
                }
                let isProtected = PathSafetyGuard.isProtectedProcess(pid: pid, name: displayName, path: path)
                meta = CachedMeta(path: path, appBundle: bundle, name: displayName, isProtected: isProtected)
            }
            nextMeta[pid] = meta

            items.append(ProcessDiskIOItem(
                pid: pid,
                name: meta.name,
                executablePath: meta.path,
                appBundlePath: meta.appBundle,
                readBps: max(0, readBps),
                writeBps: max(0, writeBps),
                totalReadBytes: Int64(min(readBytes, UInt64(Int64.max))),
                totalWriteBytes: Int64(min(writeBytes, UInt64(Int64.max))),
                isSystemProtected: meta.isProtected
            ))
        }

        prevSamples = nextSamples
        metaCache = nextMeta

        items.sort { a, b in
            if a.totalBps != b.totalBps { return a.totalBps > b.totalBps }
            if a.totalBytes != b.totalBytes { return a.totalBytes > b.totalBytes }
            return a.pid < b.pid
        }
        return Array(items.prefix(40))
    }
}

// MARK: - Per-Process Network I/O Monitor (Native macOS nettop -P -L 1 -n)

actor NetworkIOMonitorCollector {
    struct RawNettopRow: Equatable, Sendable {
        let pid: Int32
        let rawName: String
        let bytesIn: UInt64
        let bytesOut: UInt64
    }

    private struct NetSample {
        let bytesIn: UInt64
        let bytesOut: UInt64
        let uptime: TimeInterval
    }

    private struct CachedMeta {
        let path: String
        let appBundle: String?
        let name: String
        let isProtected: Bool
    }

    private var prevSamples: [Int32: NetSample] = [:]
    private var metaCache: [Int32: CachedMeta] = [:]

    /// Pure parser for `/usr/bin/nettop -P -L 1 -n -J bytes_in,bytes_out -x` CSV output.
    nonisolated static func parseNettopOutput(_ text: String) -> [RawNettopRow] {
        var rows: [RawNettopRow] = []
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix(",") || line.lowercased().hasPrefix("time,") { continue }
            let cols = line.split(separator: ",", omittingEmptySubsequences: false)
            guard cols.count >= 3 else { continue }
            let procCol = String(cols[0])
            guard let dotIdx = procCol.lastIndex(of: ".") else { continue }
            let pidStr = String(procCol[procCol.index(after: dotIdx)...])
            guard let pid = Int32(pidStr), pid > 0 else { continue }
            let rawName = String(procCol[..<dotIdx]).trimmingCharacters(in: .whitespaces)
            let bytesIn = UInt64(cols[1].trimmingCharacters(in: .whitespaces)) ?? 0
            let bytesOut = UInt64(cols[2].trimmingCharacters(in: .whitespaces)) ?? 0
            rows.append(RawNettopRow(pid: pid, rawName: rawName, bytesIn: bytesIn, bytesOut: bytesOut))
        }
        return rows
    }

    func sampleNetworkIO() async -> [ProcessNetworkIOItem] {
        let output = await Task.detached(priority: .utility) { () -> String in
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
            proc.arguments = [
                "-P", "-L", "1", "-n",
                "-k", "state,interface,rx_dupe,rx_ooo,re-tx,rtt_avg,rcvsize,tx_win,tc_class,tc_mgt,cc_algo,P,C,R,W,arch",
                "-J", "bytes_in,bytes_out",
                "-x"
            ]
            let pipe = Pipe()
            proc.standardOutput = pipe
            proc.standardError = FileHandle.nullDevice
            do {
                try proc.run()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                proc.waitUntilExit()
                return String(decoding: data, as: UTF8.self)
            } catch {
                return ""
            }
        }.value

        let rows = Self.parseNettopOutput(output)
        guard !rows.isEmpty else { return [] }

        let now = ProcessInfo.processInfo.systemUptime
        var nextSamples: [Int32: NetSample] = [:]
        var nextMeta: [Int32: CachedMeta] = [:]
        var items: [ProcessNetworkIOItem] = []
        var pathBuf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))

        for row in rows {
            if row.bytesIn == 0 && row.bytesOut == 0 { continue }
            nextSamples[row.pid] = NetSample(bytesIn: row.bytesIn, bytesOut: row.bytesOut, uptime: now)

            var downBps: Double = 0
            var upBps: Double = 0
            if let prev = prevSamples[row.pid], now > prev.uptime {
                let dt = now - prev.uptime
                if row.bytesIn >= prev.bytesIn {
                    downBps = Double(row.bytesIn - prev.bytesIn) / dt
                }
                if row.bytesOut >= prev.bytesOut {
                    upBps = Double(row.bytesOut - prev.bytesOut) / dt
                }
            }

            let meta: CachedMeta
            if let cached = metaCache[row.pid] {
                meta = cached
            } else {
                let pathLen = pathBuf.withUnsafeMutableBytes {
                    proc_pidpath(row.pid, $0.baseAddress, UInt32($0.count))
                }
                let path = pathLen > 0 ? String(cString: pathBuf) : ""
                let bundle = ProcessMonitorCollector.findAppBundle(for: path)
                let displayName: String
                if let bundle {
                    displayName = URL(fileURLWithPath: bundle).deletingPathExtension().lastPathComponent
                } else if !path.isEmpty {
                    displayName = URL(fileURLWithPath: path).lastPathComponent
                } else {
                    displayName = row.rawName.isEmpty ? "PID \(row.pid)" : row.rawName
                }
                let isProtected = PathSafetyGuard.isProtectedProcess(pid: row.pid, name: displayName, path: path)
                meta = CachedMeta(path: path, appBundle: bundle, name: displayName, isProtected: isProtected)
            }
            nextMeta[row.pid] = meta

            items.append(ProcessNetworkIOItem(
                pid: row.pid,
                name: meta.name,
                executablePath: meta.path,
                appBundlePath: meta.appBundle,
                downBps: max(0, downBps),
                upBps: max(0, upBps),
                totalInBytes: Int64(min(row.bytesIn, UInt64(Int64.max))),
                totalOutBytes: Int64(min(row.bytesOut, UInt64(Int64.max))),
                isSystemProtected: meta.isProtected
            ))
        }

        prevSamples = nextSamples
        metaCache = nextMeta

        items.sort { a, b in
            if a.totalBps != b.totalBps { return a.totalBps > b.totalBps }
            if a.totalBytes != b.totalBytes { return a.totalBytes > b.totalBytes }
            return a.pid < b.pid
        }
        return Array(items.prefix(40))
    }
}
