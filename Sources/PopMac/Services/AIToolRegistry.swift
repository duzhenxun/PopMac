import Foundation

// MARK: - Compile-Time Read-Only Tool Allowlist (NO read_file, NO shell, NO write tools)

enum PopMacReadOnlyTool: String, CaseIterable, Sendable {
    case getSystemHealth = "get_system_health"
    case getTopProcesses = "get_top_processes"
    case listListeningPorts = "list_listening_ports"
    case listStartupItems = "list_startup_items"
    case getSecurityAudit = "get_security_audit"
    case getJunkSummary = "get_junk_summary"
    case getLargeFilesSummary = "get_large_files_summary"
    case getDuplicateOrPhotoSummary = "get_duplicate_or_photo_summary"

    static let maxToolResultChars = 3500
    static let maxToolRounds = 2

    /// Tools that scan user directory metadata (never file contents).
    /// Blocked when the user disables `allowDiskScan`.
    var requiresDiskScan: Bool {
        switch self {
        case .getJunkSummary, .getLargeFilesSummary, .getDuplicateOrPhotoSummary:
            return true
        case .getSystemHealth, .getTopProcesses, .listListeningPorts, .listStartupItems, .getSecurityAudit:
            return false
        }
    }

    static func openAIToolsPayload(allowDiskScan: Bool) -> [[String: Any]] {
        allCases.compactMap { tool in
            if tool.requiresDiskScan && !allowDiskScan {
                return nil
            }
            return tool.openAIFunctionSpec
        }
    }

    var openAIFunctionSpec: [String: Any] {
        switch self {
        case .getSystemHealth:
            return Self.spec(
                name: rawValue,
                description: "Read current CPU, GPU, memory, and disk usage metrics only (no files).",
                properties: [:],
                required: []
            )
        case .getTopProcesses:
            return Self.spec(
                name: rawValue,
                description: "List top running processes ranked by memory or CPU usage (PID, name, CPU%, memory MB; no argv).",
                properties: [
                    "sortBy": [
                        "type": "string",
                        "enum": ["memory", "cpu"],
                        "description": "Sort order."
                    ],
                    "limit": [
                        "type": "integer",
                        "minimum": 1,
                        "maximum": 15,
                        "description": "Maximum number of processes (1-15)."
                    ]
                ],
                required: []
            )
        case .listListeningPorts:
            return Self.spec(
                name: rawValue,
                description: "List active listening TCP/UDP network ports with process name and bind scope.",
                properties: [
                    "limit": [
                        "type": "integer",
                        "minimum": 1,
                        "maximum": 20,
                        "description": "Maximum number of ports (1-20)."
                    ]
                ],
                required: []
            )
        case .listStartupItems:
            return Self.spec(
                name: rawValue,
                description: "List macOS LaunchAgent/LaunchDaemon startup items with label, scope, enabled state, and code-sign status.",
                properties: [
                    "limit": [
                        "type": "integer",
                        "minimum": 1,
                        "maximum": 20,
                        "description": "Maximum number of items (1-20)."
                    ]
                ],
                required: []
            )
        case .getSecurityAudit:
            return Self.spec(
                name: rawValue,
                description: "Return PopMac security audit score and redacted risk findings.",
                properties: [
                    "rescan": [
                        "type": "boolean",
                        "description": "Run a fresh audit before returning results."
                    ]
                ],
                required: []
            )
        case .getJunkSummary:
            return Self.spec(
                name: rawValue,
                description: "Return aggregated reclaimable junk categories (sizes and counts only; no file contents).",
                properties: [
                    "rescan": [
                        "type": "boolean",
                        "description": "Run a fresh junk metadata scan before returning."
                    ]
                ],
                required: []
            )
        case .getLargeFilesSummary:
            return Self.spec(
                name: rawValue,
                description: "Return summary of large files by metadata only (redacted name/path, size MB, category, modified date; never reads file contents).",
                properties: [
                    "rescan": [
                        "type": "boolean",
                        "description": "Run a fresh large-file metadata scan."
                    ],
                    "limit": [
                        "type": "integer",
                        "minimum": 1,
                        "maximum": 10,
                        "description": "Maximum items to include (1-10)."
                    ]
                ],
                required: []
            )
        case .getDuplicateOrPhotoSummary:
            return Self.spec(
                name: rawValue,
                description: "Return locally computed duplicate-file or similar-photo group counts and reclaimable size only (never uploads images or file bytes).",
                properties: [
                    "kind": [
                        "type": "string",
                        "enum": ["duplicates", "similar_photos"],
                        "description": "Summary type."
                    ],
                    "rescan": [
                        "type": "boolean",
                        "description": "Run a fresh local scan before returning."
                    ]
                ],
                required: ["kind"]
            )
        }
    }

    private static func spec(
        name: String,
        description: String,
        properties: [String: Any],
        required: [String]
    ) -> [String: Any] {
        [
            "type": "function",
            "function": [
                "name": name,
                "description": description,
                "parameters": [
                    "type": "object",
                    "properties": properties,
                    "required": required,
                    "additionalProperties": false
                ]
            ]
        ]
    }
}

// MARK: - Tool Loop Models

struct AIToolCallRequest: Sendable, Equatable {
    let id: String
    let name: String
    let argumentsJSON: String

    var parsedArguments: [String: Any] {
        guard let data = argumentsJSON.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return [:]
        }
        return obj
    }

    var openAIPayload: [String: Any] {
        [
            "id": id,
            "type": "function",
            "function": [
                "name": name,
                "arguments": argumentsJSON.isEmpty ? "{}" : argumentsJSON
            ]
        ]
    }
}

struct AIToolCallResult: Sendable, Equatable {
    let toolCallId: String
    let name: String
    let sanitizedJSON: String

    static func error(call: AIToolCallRequest, code: String, message: String) -> AIToolCallResult {
        let json = PopMacPrivacyRedactor.encodeSanitized([
            "error": code,
            "message": message
        ])
        return AIToolCallResult(toolCallId: call.id, name: call.name, sanitizedJSON: json)
    }
}

enum AIChatTurnOutput: Sendable {
    case text(String, loopToken: String?)
    case toolCalls([AIToolCallRequest], assistantContent: String, loopToken: String?)
}

@MainActor
protocol PopMacReadOnlyToolExecutor: AnyObject {
    func executeReadOnlyTool(_ call: AIToolCallRequest, allowDiskScan: Bool) async -> AIToolCallResult
}

// MARK: - Privacy Redactor

enum PopMacPrivacyRedactor {
    static let redactedSensitivePath = "[redacted-sensitive-path]"

    private static let sensitiveSubstrings: [String] = [
        "/.ssh/", "/.ssh",
        "/.aws/", "/.aws",
        "/.gnupg/", "/.gnupg",
        "/.kube/", "/.kube",
        "/library/keychains",
        "/cookies",
        "/login data",
        "/web data",
        "/local storage/leveldb",
        "/.netrc",
        "/.npmrc",
        "/.pypirc"
    ]

    private static let sensitiveFileSuffixes: [String] = [
        ".pem", ".p12", ".pfx", ".key", ".keystore", ".jks", ".kdbx",
        "id_rsa", "id_ed25519", "id_ecdsa", "id_dsa",
        ".credentials", "credentials.json"
    ]

    static func isSensitivePath(_ rawPath: String) -> Bool {
        let normalized = rawPath
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\", with: "/")
            .lowercased()
        guard !normalized.isEmpty else { return false }

        if sensitiveSubstrings.contains(where: { normalized.contains($0) }) {
            return true
        }

        let lastComponent = (normalized as NSString).lastPathComponent
        if lastComponent == ".env" || lastComponent.hasPrefix(".env.") {
            return true
        }
        if sensitiveFileSuffixes.contains(where: { lastComponent.hasSuffix($0) || lastComponent == $0 }) {
            return true
        }
        return false
    }

    static func redactPath(_ rawPath: String, homeDirectory: String = NSHomeDirectory()) -> String {
        let trimmed = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        if isSensitivePath(trimmed) {
            return redactedSensitivePath
        }

        let cleanHome = homeDirectory.hasSuffix("/")
            ? String(homeDirectory.dropLast())
            : homeDirectory
        var result = trimmed
        if !cleanHome.isEmpty && result.hasPrefix(cleanHome) {
            result = "~" + result.dropFirst(cleanHome.count)
        } else if result.hasPrefix("/Users/") {
            // Also redact any other /Users/<username>/... path
            let rest = result.dropFirst("/Users/".count)
            if let slashIdx = rest.firstIndex(of: "/") {
                result = "~" + rest[slashIdx...]
            } else {
                result = "~"
            }
        }
        return result
    }

    static func encodeSanitized(_ object: Any, maxChars: Int = PopMacReadOnlyTool.maxToolResultChars) -> String {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) else {
            return "{\"error\":\"encode_failed\"}"
        }
        return clipJSON(data, maxChars: maxChars)
    }

    static func clipJSON(_ data: Data, maxChars: Int = PopMacReadOnlyTool.maxToolResultChars) -> String {
        let raw = String(data: data, encoding: .utf8) ?? "{}"
        if raw.count <= maxChars {
            return raw
        }
        let budget = max(64, maxChars - 64)
        let preview = String(raw.prefix(budget))
        let fallback: [String: Any] = [
            "truncated": true,
            "preview": preview
        ]
        if let fData = try? JSONSerialization.data(withJSONObject: fallback, options: [.sortedKeys]),
           let fStr = String(data: fData, encoding: .utf8),
           fStr.count <= maxChars {
            return fStr
        }
        return "{\"truncated\":true}"
    }
}
