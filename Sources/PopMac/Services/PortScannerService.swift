import Darwin
import Foundation

actor PortScannerService {
    private static let wellKnownPorts: [Int: String] = [
        22: "SSH",
        53: "DNS",
        80: "HTTP",
        443: "HTTPS",
        3000: "Node / Next",
        3001: "Dev Web",
        3306: "MySQL",
        4000: "Dev API",
        5000: "AirPlay / Flask",
        5173: "Vite",
        5432: "PostgreSQL",
        6379: "Redis",
        7000: "AirPlay",
        7890: "Proxy",
        8000: "HTTP Dev",
        8080: "HTTP Proxy",
        8081: "Metro / Dev",
        8443: "HTTPS Alt",
        8888: "Jupyter",
        9000: "PHP-FPM / Sonar",
        9090: "Prometheus",
        9222: "Chrome Debug",
        11434: "Ollama",
        27017: "MongoDB"
    ]

    func scanPorts() async -> [PortEntry] {
        async let lsofTask = runCommand("/usr/sbin/lsof", arguments: ["-nP", "-iTCP", "-iUDP"])
        async let psTask = runCommand("/bin/ps", arguments: ["-axo", "pid=,ppid=,command="])
        let output = await lsofTask
        let psOut = await psTask
        guard !output.isEmpty else { return [] }
        let rawEntries = Self.parseLsofOutput(output)
        return Self.enrichPortEntries(rawEntries, psOutput: psOut)
    }

    private struct PSProcRecord {
        let ppid: Int32
        let commandLine: String
    }

    private nonisolated static let runtimeBinaries: Set<String> = [
        "node", "nodejs", "bun", "deno", "tsx", "python", "python3", "python3.9", "python3.10",
        "python3.11", "python3.12", "python3.13", "java", "ruby", "php", "perl", "go", "uv", "uvicorn",
        "sh", "bash", "zsh", "electron"
    ]

    nonisolated static func enrichPortEntries(_ entries: [PortEntry], psOutput: String) -> [PortEntry] {
        // 1. Parse all PID -> (ppid, full commandLine) from one single ps snapshot
        var psTable: [Int32: PSProcRecord] = [:]
        for rawLine in psOutput.split(separator: "\n") {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            var idx = trimmed.startIndex
            func nextToken() -> String? {
                while idx < trimmed.endIndex && trimmed[idx].isWhitespace {
                    idx = trimmed.index(after: idx)
                }
                guard idx < trimmed.endIndex else { return nil }
                let start = idx
                while idx < trimmed.endIndex && !trimmed[idx].isWhitespace {
                    idx = trimmed.index(after: idx)
                }
                return String(trimmed[start..<idx])
            }
            guard let pidStr = nextToken(), let pid = Int32(pidStr),
                  let ppidStr = nextToken(), let ppid = Int32(ppidStr) else { continue }
            while idx < trimmed.endIndex && trimmed[idx].isWhitespace {
                idx = trimmed.index(after: idx)
            }
            let cmd = String(trimmed[idx...])
            psTable[pid] = PSProcRecord(ppid: ppid, commandLine: cmd)
        }

        // 2. Cache enrichment per unique PID
        struct EnrichedMeta {
            let displayAppName: String
            let iconPath: String?
            let commandLine: String
            let workingDirectory: String?
            let runtimeTarget: String?
            let callerAppName: String?
        }

        var pidPathCache: [Int32: String] = [:]
        func resolvePidPath(_ pid: Int32) -> String {
            if let cached = pidPathCache[pid] { return cached }
            var buf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
            let len = buf.withUnsafeMutableBytes { proc_pidpath(pid, $0.baseAddress, UInt32($0.count)) }
            let path = len > 0 ? String(cString: buf) : ""
            pidPathCache[pid] = path
            return path
        }

        var metaCache: [Int32: EnrichedMeta] = [:]
        let home = FileManager.default.homeDirectoryForCurrentUser.path

        return entries.map { entry in
            let meta: EnrichedMeta
            if let cached = metaCache[entry.pid] {
                meta = cached
            } else {
                let execPath = entry.executablePath.isEmpty ? resolvePidPath(entry.pid) : entry.executablePath
                let psRec = psTable[entry.pid]
                let cmdLine = psRec?.commandLine ?? ""
                let cwd = Self.resolveProcessCWD(pid: entry.pid)

                // Resolve enclosing .app bundle for direct GUI apps (fixes truncated "ControlCe", "com.docke", "Google")
                let directAppBundle = Self.findTopAppBundle(for: execPath)
                let baseBinaryName = execPath.isEmpty ? entry.processName : URL(fileURLWithPath: execPath).lastPathComponent
                let isRuntime = runtimeBinaries.contains(baseBinaryName.lowercased())

                // Walk parent process chain (up to 6 hops) to find which GUI app launched this process
                var callerAppName: String? = nil
                var callerAppPath: String? = nil
                var curPID = psRec?.ppid ?? 0
                var hops = 0
                var visited = Set<Int32>([entry.pid])
                while curPID > 1 && hops < 6 && visited.insert(curPID).inserted {
                    hops += 1
                    let pPath = resolvePidPath(curPID)
                    if let pApp = Self.findTopAppBundle(for: pPath) {
                        let pName = Self.localizedAppName(at: pApp)
                        if pApp != directAppBundle {
                            callerAppName = pName
                            callerAppPath = pApp
                            break
                        }
                    }
                    curPID = psTable[curPID]?.ppid ?? 0
                }

                let displayName: String
                if let directApp = directAppBundle {
                    displayName = Self.localizedAppName(at: directApp)
                } else if !baseBinaryName.isEmpty {
                    displayName = baseBinaryName
                } else {
                    displayName = entry.processName
                }

                let runtimeTarget: String? = isRuntime
                    ? Self.extractRuntimeTarget(binaryName: baseBinaryName, commandLine: cmdLine, cwd: cwd, home: home)
                    : nil

                let iconPath: String?
                if let directApp = directAppBundle {
                    iconPath = directApp
                } else if let callerApp = callerAppPath {
                    iconPath = callerApp
                } else if !execPath.isEmpty {
                    iconPath = execPath
                } else {
                    iconPath = nil
                }

                let built = EnrichedMeta(
                    displayAppName: displayName,
                    iconPath: iconPath,
                    commandLine: cmdLine,
                    workingDirectory: cwd,
                    runtimeTarget: runtimeTarget,
                    callerAppName: callerAppName
                )
                metaCache[entry.pid] = built
                meta = built
            }

            var updated = entry
            updated.displayAppName = meta.displayAppName
            updated.iconPath = meta.iconPath
            updated.commandLine = meta.commandLine
            updated.workingDirectory = meta.workingDirectory
            updated.runtimeTarget = meta.runtimeTarget
            updated.callerAppName = meta.callerAppName
            return updated
        }
    }

    /// Walks up to the outermost `.app` bundle (so Chrome Helper inside `Google Chrome.app/Contents/Frameworks/...`
    /// resolves cleanly to `/Applications/Google Chrome.app`!).
    nonisolated static func findTopAppBundle(for path: String) -> String? {
        guard !path.isEmpty else { return nil }
        let comps = (path as NSString).pathComponents
        for (idx, comp) in comps.enumerated() where comp.hasSuffix(".app") {
            let candidate = NSString.path(withComponents: Array(comps[0...idx]))
            if FileManager.default.fileExists(atPath: candidate) {
                return candidate
            }
        }
        return nil
    }

    private nonisolated static func localizedAppName(at appPath: String) -> String {
        let display = FileManager.default.displayName(atPath: appPath)
        let cleaned = display.hasSuffix(".app") ? String(display.dropLast(4)) : display
        if !cleaned.isEmpty { return cleaned }
        return URL(fileURLWithPath: appPath).deletingPathExtension().lastPathComponent
    }

    /// Reads the process's current working directory directly from Darwin kernel (fast, zero subprocess).
    private nonisolated static func resolveProcessCWD(pid: Int32) -> String? {
        var vnodeInfo = proc_vnodepathinfo()
        let size = MemoryLayout<proc_vnodepathinfo>.stride
        let res = proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &vnodeInfo, Int32(size))
        guard res == Int32(size) else { return nil }
        let path = withUnsafePointer(to: vnodeInfo.pvi_cdir.vip_path) { ptr in
            ptr.withMemoryRebound(to: CChar.self, capacity: Int(MAXPATHLEN)) { cstr in
                String(cString: cstr)
            }
        }
        guard !path.isEmpty, path != "/" else { return nil }
        return path
    }

    /// Extracts a concise human-readable script/project target from a runtime command line (e.g. node / python / java).
    nonisolated static func extractRuntimeTarget(
        binaryName: String,
        commandLine: String,
        cwd: String?,
        home: String
    ) -> String? {
        let tokens = commandLine.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        var scriptCandidate: String? = nil

        // Skip argv[0] (the runtime binary itself) and flag arguments
        var skipNext = false
        for tok in tokens.dropFirst() {
            if skipNext {
                skipNext = false
                continue
            }
            if tok == "-e" || tok == "-c" || tok == "--eval" || tok == "-r" || tok == "--require" || tok == "--import" || tok == "-cp" || tok == "-classpath" {
                skipNext = true
                continue
            }
            if tok == "-m" || tok == "-jar" {
                // Next token IS the module or jar target!
                continue
            }
            if tok.hasPrefix("-") { continue }
            scriptCandidate = tok
            break
        }

        // Format script candidate cleanly (e.g. "/Users/dds/data/ai/pop-agent/dist/server.js" -> "pop-agent/server.js" or "@scope/pkg")
        var scriptLabel: String? = nil
        if let raw = scriptCandidate, !raw.isEmpty {
            let comps = (raw as NSString).pathComponents.filter { $0 != "/" }
            if let nmIdx = comps.lastIndex(of: "node_modules"), nmIdx + 1 < comps.count {
                let pkg = comps[nmIdx + 1]
                if pkg.hasPrefix("@"), nmIdx + 2 < comps.count {
                    scriptLabel = "\(pkg)/\(comps[nmIdx + 2])"
                } else {
                    scriptLabel = pkg
                }
            } else if comps.count >= 2 {
                let last = comps.last ?? raw
                let parent = comps[comps.count - 2]
                let genericFolders: Set<String> = ["bin", "dist", "build", "src", "lib", "out", ".bin", "scripts"]
                if genericFolders.contains(parent.lowercased()), comps.count >= 3 {
                    scriptLabel = "\(comps[comps.count - 3])/\(last)"
                } else {
                    scriptLabel = "\(parent)/\(last)"
                }
            } else {
                scriptLabel = raw
            }
        }

        // Extract meaningful project folder name from CWD (skip generic "/" or home root)
        var projectFolder: String? = nil
        if let cwd, !cwd.isEmpty, cwd != "/", cwd != home {
            let folder = URL(fileURLWithPath: cwd).lastPathComponent
            if !folder.isEmpty && folder != "Desktop" && folder != "Documents" && folder != "Downloads" {
                projectFolder = folder
            }
        }

        if let proj = projectFolder, let sc = scriptLabel {
            if sc.lowercased().contains(proj.lowercased()) {
                return sc
            }
            let shortScript = URL(fileURLWithPath: sc).lastPathComponent
            return "\(proj) · \(shortScript)"
        }
        return scriptLabel ?? projectFolder
    }

    static func parseLsofOutput(_ output: String) -> [PortEntry] {
        var entries: [PortEntry] = []
        var seen = Set<String>()
        var pidPathCache: [Int32: String] = [:]

        for rawLine in output.split(separator: "\n") {
            let line = String(rawLine)
            if line.hasPrefix("COMMAND") { continue }
            let fields = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
            guard fields.count >= 9 else { continue }

            let procName = String(fields[0]).replacingOccurrences(of: "\\x20", with: " ")
            guard let pid = Int32(fields[1]) else { continue }
            let user = String(fields[2])
            let proto = String(fields[7]).uppercased()
            guard proto == "TCP" || proto == "UDP" else { continue }

            // Reconstruct the NAME + optional (STATE) tail
            let tail = fields[8...].joined(separator: " ")
            var state = proto == "UDP" ? "UDP" : "UNKNOWN"
            var addressPart = tail

            if let openParen = tail.lastIndex(of: "("),
               let closeParen = tail.lastIndex(of: ")"),
               openParen < closeParen {
                state = String(tail[tail.index(after: openParen)..<closeParen]).uppercased()
                addressPart = String(tail[..<openParen]).trimmingCharacters(in: .whitespaces)
            }

            var localAddr = addressPart
            var remoteAddr = ""
            if let arrow = addressPart.range(of: "->") {
                localAddr = String(addressPart[..<arrow.lowerBound])
                remoteAddr = String(addressPart[arrow.upperBound...])
            }

            guard let colonIdx = localAddr.lastIndex(of: ":") else { continue }
            let hostPart = String(localAddr[..<colonIdx])
            let portStr = String(localAddr[localAddr.index(after: colonIdx)...])
            guard let port = Int(portStr), port > 0 else { continue }

            let exposed = hostPart == "*" || hostPart == "0.0.0.0" || hostPart == "[::]"
            let uniqueKey = "\(proto):\(pid):\(localAddr):\(remoteAddr):\(state)"
            if seen.contains(uniqueKey) { continue }
            seen.insert(uniqueKey)

            let execPath: String
            if let cached = pidPathCache[pid] {
                execPath = cached
            } else {
                var buf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
                let len = buf.withUnsafeMutableBytes { proc_pidpath(pid, $0.baseAddress, UInt32($0.count)) }
                let resolved = len > 0 ? String(cString: buf) : ""
                pidPathCache[pid] = resolved
                execPath = resolved
            }

            entries.append(PortEntry(
                id: uniqueKey,
                port: port,
                proto: proto,
                state: state,
                localAddress: localAddr,
                remoteAddress: remoteAddr,
                pid: pid,
                processName: procName,
                user: user,
                executablePath: execPath,
                isExposedAllInterfaces: exposed && (state == "LISTEN" || proto == "UDP"),
                devTag: wellKnownPorts[port]
            ))
        }

        return entries.sorted { a, b in
            if a.isListening != b.isListening { return a.isListening && !b.isListening }
            if a.port != b.port { return a.port < b.port }
            return a.pid < b.pid
        }
    }

    private func runCommand(_ path: String, arguments: [String]) async -> String {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: path)
                proc.arguments = arguments
                let pipe = Pipe()
                proc.standardOutput = pipe
                proc.standardError = Pipe()

                do {
                    try proc.run()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    proc.waitUntilExit()
                    let text = String(data: data, encoding: .utf8) ?? ""
                    continuation.resume(returning: text)
                } catch {
                    continuation.resume(returning: "")
                }
            }
        }
    }
}
