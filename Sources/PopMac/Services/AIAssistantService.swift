import Foundation

// MARK: - AI Provider & Config

enum AIProviderPreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case popmacCloud = "PopMac Cloud"
    case deepseek = "DeepSeek"
    case qwen = "Qwen"
    case openai = "OpenAI"
    case zhipu = "Zhipu GLM"
    case ollama = "Ollama"
    case custom = "Custom"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .popmacCloud: return "PopMac Cloud"
        case .deepseek: return "DeepSeek"
        case .qwen: return L10n.t("ai.provider.qwen")
        case .openai: return "OpenAI"
        case .zhipu: return L10n.t("ai.provider.zhipu")
        case .ollama: return L10n.t("ai.provider.ollama")
        case .custom: return L10n.t("ai.provider.custom")
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .popmacCloud: return "https://popmac.app/api/v1"
        case .deepseek: return "https://api.deepseek.com/v1"
        case .qwen: return "https://dashscope.aliyuncs.com/compatible-mode/v1"
        case .openai: return "https://api.openai.com/v1"
        case .zhipu: return "https://open.bigmodel.cn/api/paas/v4"
        case .ollama: return "http://127.0.0.1:11434/v1"
        case .custom: return "https://api.openai.com/v1"
        }
    }

    var defaultModel: String {
        switch self {
        case .popmacCloud: return "popmac-cloud-auto"
        case .deepseek: return "deepseek-chat"
        case .qwen: return "qwen-plus"
        case .openai: return "gpt-4o-mini"
        case .zhipu: return "glm-4-flash"
        case .ollama: return "qwen2.5:7b"
        case .custom: return "gpt-4o-mini"
        }
    }

    var requiresAPIKey: Bool { self != .ollama }
}

struct AIConfig: Codable, Equatable, Sendable {
    var provider: AIProviderPreset = .popmacCloud
    var baseURL: String = AIProviderPreset.popmacCloud.defaultBaseURL
    var apiKey: String = ""
    var model: String = AIProviderPreset.popmacCloud.defaultModel

    var isReadyForRemoteCall: Bool {
        let trimmedURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty, !trimmedModel.isEmpty else { return false }
        if provider.requiresAPIKey {
            return !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return true
    }

    private static let storageKey = "popmac.ai.config.v1"
    private static let legacyStorageKey = "macpulse.ai.config.v1"

    static func load() -> AIConfig {
        var config: AIConfig
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(AIConfig.self, from: data) {
            config = decoded
        } else if let legacyData = UserDefaults.standard.data(forKey: legacyStorageKey),
                  let decoded = try? JSONDecoder().decode(AIConfig.self, from: legacyData) {
            config = decoded
            config.save()
        } else {
            config = AIConfig()
        }

        if config.provider == .popmacCloud {
            config.baseURL = AIProviderPreset.popmacCloud.defaultBaseURL
            config.model = AIProviderPreset.popmacCloud.defaultModel
            config.apiKey = PopMacCloudKeychain.loadToken() ?? ""
        }
        return config
    }

    func save() {
        // Never persist PopMac Cloud session token in plain UserDefaults; it lives in Keychain
        var sanitized = self
        if sanitized.provider == .popmacCloud {
            sanitized.apiKey = ""
        }
        if let data = try? JSONEncoder().encode(sanitized) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}

// MARK: - AI Query & Chat Models

enum AIAskKind: String, Sendable {
    case deleteFile
    case disableStartup
    case stopProcessOrPort
    case assessRisk

    var sheetTitle: String {
        switch self {
        case .deleteFile: return L10n.t("ai.sheet.deleteTitle")
        case .disableStartup, .stopProcessOrPort: return L10n.t("ai.sheet.disableTitle")
        case .assessRisk: return L10n.t("ai.sheet.riskTitle")
        }
    }

    var impactTitle: String {
        switch self {
        case .deleteFile: return L10n.t("ai.sec.impactDelete")
        case .disableStartup, .stopProcessOrPort: return L10n.t("ai.sec.impactDisable")
        case .assessRisk: return L10n.t("ai.sec.impactRisk")
        }
    }

    var questionPhrase: String {
        switch self {
        case .deleteFile: return L10n.t("ai.sheet.deleteTitle")
        case .disableStartup, .stopProcessOrPort: return L10n.t("ai.sheet.disableTitle")
        case .assessRisk: return L10n.t("ai.sheet.riskTitle")
        }
    }

    func verdictLabel(for verdict: AIDeleteVerdict) -> String {
        switch (self, verdict) {
        case (.deleteFile, .safeToDelete): return L10n.t("ai.verdict.safeDelete")
        case (.deleteFile, .caution): return L10n.t("ai.verdict.cautionDelete")
        case (.deleteFile, .keep): return L10n.t("ai.verdict.keepDelete")

        case (.disableStartup, .safeToDelete), (.stopProcessOrPort, .safeToDelete):
            return L10n.t("ai.verdict.safeDisable")
        case (.disableStartup, .caution), (.stopProcessOrPort, .caution):
            return L10n.t("ai.verdict.cautionDisable")
        case (.disableStartup, .keep), (.stopProcessOrPort, .keep):
            return L10n.t("ai.verdict.keepEnabled")

        case (.assessRisk, .safeToDelete): return L10n.t("ai.verdict.lowRisk")
        case (.assessRisk, .caution): return L10n.t("ai.verdict.medRisk")
        case (.assessRisk, .keep): return L10n.t("ai.verdict.highRisk")
        }
    }
}

struct AIAskTarget: Identifiable, Sendable {
    let id = UUID()
    let title: String
    let path: String?
    let sizeBytes: Int64?
    let category: String
    let extraContext: String
    let kind: AIAskKind

    init(
        title: String,
        path: String?,
        sizeBytes: Int64?,
        category: String,
        extraContext: String,
        kind: AIAskKind = .deleteFile
    ) {
        self.title = title
        self.path = path
        self.sizeBytes = sizeBytes
        self.category = category
        self.extraContext = extraContext
        self.kind = kind
    }
}

enum AIDeleteVerdict: String, Sendable {
    case safeToDelete
    case caution
    case keep
}

struct AIQuickAnswer: Sendable {
    let verdict: AIDeleteVerdict
    let purpose: String
    let impact: String
    let advice: String
    let fullText: String
    let isFromRemoteAI: Bool
    let modelLabel: String
}

struct AIChatMessage: Identifiable, Codable, Sendable {
    let id: UUID
    let isUser: Bool
    let content: String
    let timestamp: Date

    init(id: UUID = UUID(), isUser: Bool, content: String, timestamp: Date = Date()) {
        self.id = id
        self.isUser = isUser
        self.content = content
        self.timestamp = timestamp
    }
}

struct ActivityLogAIReport: Sendable {
    let markdown: String
    let generatedAt: Date
    let entryCount: Int
    let totalFreedBytes: Int64
    let successCount: Int
    let failedCount: Int
    let modelLabel: String
    let isFromLLM: Bool
}

// MARK: - AI Assistant Service

actor AIAssistantService {
    func askAboutTarget(_ target: AIAskTarget, config: AIConfig) async -> AIQuickAnswer {
        if config.isReadyForRemoteCall {
            let langName = L10n.current.aiResponseLanguageInstruction
            let prompt = buildTargetPrompt(target)
            let sysPrompt = """
            You are a macOS system cleaning, performance, and security expert inside PopMac.
            Always respond in \(langName).
            Reply strictly using these 4 labeled lines (no extra preamble):
            VERDICT: choose one of [SAFE, CAUTION, KEEP]
            PURPOSE: one concise sentence explaining what this item does on macOS
            IMPACT: explain clearly what happens if deleted / disabled / ignored
            ADVICE: concise actionable recommendation
            """
            do {
                let reply = try await callChatCompletion(
                    config: config,
                    messages: [
                        ["role": "system", "content": sysPrompt],
                        ["role": "user", "content": prompt]
                    ],
                    temperature: 0.25
                )
                return parseQuickAnswer(
                    raw: reply,
                    isRemote: true,
                    modelLabel: "\(config.provider.localizedName) · \(config.model)"
                )
            } catch {
                return localFallbackAnswer(for: target, errorNote: "Remote AI error (\(error.localizedDescription)). Showing built-in guidance:")
            }
        } else {
            return localFallbackAnswer(for: target, errorNote: nil)
        }
    }

    static let maxChatHistoryRounds = 10

    /// Trims prior chat history to at most `maxRounds` turns (2 * maxRounds messages),
    /// removes empty or client-side error bubbles ("⚠️ ..."), and ensures the kept
    /// history starts with a user message so all OpenAI-compatible models stay aligned.
    static func trimChatHistory(_ history: [AIChatMessage], maxRounds: Int = maxChatHistoryRounds) -> [AIChatMessage] {
        guard maxRounds > 0 else { return [] }
        let cleaned = history.filter { msg in
            let text = msg.content.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty { return false }
            if !msg.isUser && text.hasPrefix("⚠️") { return false }
            return true
        }
        var recent = Array(cleaned.suffix(maxRounds * 2))
        while let first = recent.first, !first.isUser {
            recent.removeFirst()
        }
        return recent
    }

    func sendChat(
        history: [AIChatMessage],
        userText: String,
        systemSummary: String,
        config: AIConfig
    ) async -> Result<String, Error> {
        guard config.isReadyForRemoteCall else {
            return .failure(NSError(
                domain: "PopMac.AI",
                code: 401,
                userInfo: [NSLocalizedDescriptionKey: L10n.t("ai.setupBanner")]
            ))
        }

        let langName = L10n.current.aiResponseLanguageInstruction
        let sysPrompt = """
        You are the built-in macOS cleaning, performance, and security advisor inside PopMac.
        Always reply in \(langName). Be concise, practical, and factual without fear-mongering.
        Live snapshot of the user's Mac:
        \(systemSummary)
        """

        var payload: [[String: String]] = [["role": "system", "content": sysPrompt]]
        for msg in Self.trimChatHistory(history, maxRounds: Self.maxChatHistoryRounds) {
            payload.append(["role": msg.isUser ? "user" : "assistant", "content": msg.content])
        }
        payload.append(["role": "user", "content": userText])

        do {
            let reply = try await callChatCompletion(config: config, messages: payload, temperature: 0.4)
            return .success(reply)
        } catch {
            return .failure(error)
        }
    }

    /// Sends a multi-turn chat message with strictly allowlisted read-only PopMac tools (no read_file, no shell).
    /// Runs at most `PopMacReadOnlyTool.maxToolRounds` (2) tool rounds, then forces a final text answer.
    func sendChatWithTools(
        history: [AIChatMessage],
        userText: String,
        systemSummary: String,
        config: AIConfig,
        allowDiskScan: Bool,
        executor: PopMacReadOnlyToolExecutor
    ) async -> Result<String, Error> {
        guard config.isReadyForRemoteCall else {
            return .failure(NSError(
                domain: "PopMac.AI",
                code: 401,
                userInfo: [NSLocalizedDescriptionKey: L10n.t("ai.setupBanner")]
            ))
        }

        let langName = L10n.current.aiResponseLanguageInstruction
        let sysPrompt = """
        You are the built-in macOS cleaning, performance, and security advisor inside PopMac.
        Always reply in \(langName). Be concise, practical, and factual without fear-mongering.
        When live details are needed (e.g. top memory/CPU apps, ports, startup items, junk, large files, duplicates, similar photos, security risks), call the provided read-only PopMac tools directly instead of asking the user to run terminal commands.
        Never claim you read file contents or ran arbitrary shell commands — only read-only metadata summaries are available.
        Live snapshot of the user's Mac:
        \(systemSummary)
        """

        var payload: [[String: Any]] = [["role": "system", "content": sysPrompt]]
        for msg in Self.trimChatHistory(history, maxRounds: Self.maxChatHistoryRounds) {
            payload.append(["role": msg.isUser ? "user" : "assistant", "content": msg.content])
        }
        payload.append(["role": "user", "content": userText])

        var loopToken: String? = nil

        for round in 0...PopMacReadOnlyTool.maxToolRounds {
            let isFinalRound = (round == PopMacReadOnlyTool.maxToolRounds)
            do {
                let turn = try await callChatCompletionWithTools(
                    config: config,
                    messages: payload,
                    temperature: 0.4,
                    allowDiskScan: allowDiskScan,
                    toolChoiceNone: isFinalRound,
                    toolRound: round,
                    loopToken: loopToken
                )
                switch turn {
                case .text(let reply, _):
                    return .success(reply)
                case .toolCalls(let calls, let assistantContent, let nextToken):
                    if let nextToken, !nextToken.isEmpty {
                        loopToken = nextToken
                    }
                    if isFinalRound || calls.isEmpty {
                        return .success(assistantContent)
                    }
                    // Strictly accept only allowlisted tools (double-checked inside executor as well)
                    let assistantMsg: [String: Any] = [
                        "role": "assistant",
                        "content": assistantContent,
                        "tool_calls": calls.map(\.openAIPayload)
                    ]
                    payload.append(assistantMsg)

                    for call in calls {
                        let result = await executor.executeReadOnlyTool(call, allowDiskScan: allowDiskScan)
                        payload.append([
                            "role": "tool",
                            "tool_call_id": result.toolCallId,
                            "name": result.name,
                            "content": result.sanitizedJSON
                        ])
                    }
                }
            } catch {
                let nsErr = error as NSError
                // Graceful fallback if a BYOK/Ollama endpoint does not support OpenAI `tools`
                if round == 0 && config.provider != .popmacCloud && nsErr.code == 400 {
                    return await sendChat(
                        history: history,
                        userText: userText,
                        systemSummary: systemSummary,
                        config: config
                    )
                }
                return .failure(error)
            }
        }

        return .failure(NSError(
            domain: "PopMac.AI",
            code: -3,
            userInfo: [NSLocalizedDescriptionKey: "Exceeded maximum read-only tool rounds"]
        ))
    }

    func testConnection(config: AIConfig) async -> Result<String, Error> {
        guard config.isReadyForRemoteCall else {
            return .failure(NSError(
                domain: "PopMac.AI",
                code: 400,
                userInfo: [NSLocalizedDescriptionKey: "Enter Base URL, Model Name, and API Key first."]
            ))
        }
        let start = Date()
        do {
            let reply = try await callChatCompletion(
                config: config,
                messages: [["role": "user", "content": "Reply with: OK"]],
                temperature: 0
            )
            let ms = Int(Date().timeIntervalSince(start) * 1000)
            return .success("OK (\(ms) ms) · \(reply.prefix(32))")
        } catch {
            return .failure(error)
        }
    }

    func detectOllamaModels(baseURL: String) async -> [String] {
        let hostRoot = baseURL
            .replacingOccurrences(of: "/v1", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        guard let url = URL(string: "\(hostRoot)/api/tags") else { return [] }
        var req = URLRequest(url: url)
        req.timeoutInterval = 3.0
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let models = json["models"] as? [[String: Any]] else {
                return []
            }
            return models.compactMap { $0["name"] as? String }
        } catch {
            return []
        }
    }

    private func callChatCompletion(
        config: AIConfig,
        messages: [[String: String]],
        temperature: Double,
        maxTokens: Int = 1800,
        timeout: TimeInterval = 30
    ) async throws -> String {
        let trimmedBase = config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        let endpointStr = trimmedBase.hasSuffix("/chat/completions")
            ? trimmedBase
            : "\(trimmedBase)/chat/completions"

        guard let url = URL(string: endpointStr) else {
            throw NSError(domain: "PopMac.AI", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL: \(endpointStr)"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")
        if config.provider == .popmacCloud {
            request.setValue(maxTokens >= 3000 ? "batch" : "chat", forHTTPHeaderField: "X-PopMac-Action")
            DeviceIdentity.applyHeaders(to: &request)
        }
        let key = config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }

        let body: [String: Any] = [
            "model": config.model.trimmingCharacters(in: .whitespacesAndNewlines),
            "messages": messages,
            "temperature": temperature,
            "max_tokens": maxTokens
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw NSError(domain: "PopMac.AI", code: -1, userInfo: [NSLocalizedDescriptionKey: "No valid HTTP response"])
        }

        if http.value(forHTTPHeaderField: "X-PopMac-Device-Warning") == "1" {
            let count = Int(http.value(forHTTPHeaderField: "X-PopMac-Device-Count") ?? "") ?? 0
            let limit = Int(http.value(forHTTPHeaderField: "X-PopMac-Device-Limit") ?? "") ?? 5
            let blocked = http.value(forHTTPHeaderField: "X-PopMac-Device-Blocked") == "1"
            let rawMsg = http.value(forHTTPHeaderField: "X-PopMac-Device-Warning-Msg") ?? ""
            let decodedMsg = rawMsg.removingPercentEncoding?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            DispatchQueue.main.async {
                let localizedMsg: String
                if count > 0 && limit > 0 {
                    localizedMsg = blocked
                        ? L10n.fmt("cloud.deviceBlockedFmt", count, limit)
                        : L10n.fmt("cloud.deviceWarningFmt", count, limit)
                } else if !decodedMsg.isEmpty {
                    localizedMsg = decodedMsg
                } else {
                    localizedMsg = L10n.fmt("cloud.deviceWarningFmt", max(count, limit + 1), limit)
                }
                NotificationCenter.default.post(
                    name: .popMacCloudDeviceWarning,
                    object: nil,
                    userInfo: [
                        "message": localizedMsg,
                        "count": count,
                        "limit": limit,
                        "blocked": blocked
                    ]
                )
            }
        }

        let isMemberHeader = http.value(forHTTPHeaderField: "X-PopMac-Lifetime-Member") == "1"
        if !isMemberHeader,
           let remStr = http.value(forHTTPHeaderField: "X-PopMac-Credits-Remaining"),
           let remaining = Int(remStr) {
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .popMacCloudCreditsUpdated,
                    object: nil,
                    userInfo: ["remaining": remaining]
                )
            }
        }

        guard (200...299).contains(http.statusCode) else {
            if let errObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errMsg = errObj["error"] as? String, !errMsg.isEmpty {
                throw NSError(
                    domain: "PopMac.AI",
                    code: http.statusCode,
                    userInfo: [NSLocalizedDescriptionKey: errMsg]
                )
            }
            let errBody = String(data: data, encoding: .utf8) ?? ""
            throw NSError(
                domain: "PopMac.AI",
                code: http.statusCode,
                userInfo: [NSLocalizedDescriptionKey: "HTTP \(http.statusCode): \(String(errBody.prefix(180)))"]
            )
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw NSError(domain: "PopMac.AI", code: -2, userInfo: [NSLocalizedDescriptionKey: "Unable to parse choices.message.content"])
        }

        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func callChatCompletionWithTools(
        config: AIConfig,
        messages: [[String: Any]],
        temperature: Double,
        allowDiskScan: Bool,
        toolChoiceNone: Bool,
        toolRound: Int,
        loopToken: String?,
        maxTokens: Int = 1800,
        timeout: TimeInterval = 45
    ) async throws -> AIChatTurnOutput {
        let trimmedBase = config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        let endpointStr = trimmedBase.hasSuffix("/chat/completions")
            ? trimmedBase
            : "\(trimmedBase)/chat/completions"

        guard let url = URL(string: endpointStr) else {
            throw NSError(domain: "PopMac.AI", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL: \(endpointStr)"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")
        if config.provider == .popmacCloud {
            request.setValue("chat", forHTTPHeaderField: "X-PopMac-Action")
            request.setValue("readonly-v1", forHTTPHeaderField: "X-PopMac-Tools")
            request.setValue(allowDiskScan ? "1" : "0", forHTTPHeaderField: "X-PopMac-Allow-Disk-Scan")
            request.setValue(String(toolRound), forHTTPHeaderField: "X-PopMac-Tool-Round")
            if let loopToken, !loopToken.isEmpty {
                request.setValue(loopToken, forHTTPHeaderField: "X-PopMac-Tool-Loop-Token")
            }
            DeviceIdentity.applyHeaders(to: &request)
        }
        let key = config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }

        var body: [String: Any] = [
            "model": config.model.trimmingCharacters(in: .whitespacesAndNewlines),
            "messages": messages,
            "temperature": temperature,
            "max_tokens": maxTokens
        ]
        // PopMac Cloud replaces `tools` server-side from its immutable allowlist; send only for BYOK/Ollama
        if config.provider != .popmacCloud {
            let tools = PopMacReadOnlyTool.openAIToolsPayload(allowDiskScan: allowDiskScan)
            if !tools.isEmpty {
                body["tools"] = tools
                body["tool_choice"] = toolChoiceNone ? "none" : "auto"
            }
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw NSError(domain: "PopMac.AI", code: -1, userInfo: [NSLocalizedDescriptionKey: "No valid HTTP response"])
        }

        if http.value(forHTTPHeaderField: "X-PopMac-Device-Warning") == "1" {
            let count = Int(http.value(forHTTPHeaderField: "X-PopMac-Device-Count") ?? "") ?? 0
            let limit = Int(http.value(forHTTPHeaderField: "X-PopMac-Device-Limit") ?? "") ?? 5
            let blocked = http.value(forHTTPHeaderField: "X-PopMac-Device-Blocked") == "1"
            let rawMsg = http.value(forHTTPHeaderField: "X-PopMac-Device-Warning-Msg") ?? ""
            let decodedMsg = rawMsg.removingPercentEncoding?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            DispatchQueue.main.async {
                let localizedMsg: String
                if count > 0 && limit > 0 {
                    localizedMsg = blocked
                        ? L10n.fmt("cloud.deviceBlockedFmt", count, limit)
                        : L10n.fmt("cloud.deviceWarningFmt", count, limit)
                } else if !decodedMsg.isEmpty {
                    localizedMsg = decodedMsg
                } else {
                    localizedMsg = L10n.fmt("cloud.deviceWarningFmt", max(count, limit + 1), limit)
                }
                NotificationCenter.default.post(
                    name: .popMacCloudDeviceWarning,
                    object: nil,
                    userInfo: [
                        "message": localizedMsg,
                        "count": count,
                        "limit": limit,
                        "blocked": blocked
                    ]
                )
            }
        }

        let isMemberHeader = http.value(forHTTPHeaderField: "X-PopMac-Lifetime-Member") == "1"
        if !isMemberHeader,
           let remStr = http.value(forHTTPHeaderField: "X-PopMac-Credits-Remaining"),
           let remaining = Int(remStr) {
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .popMacCloudCreditsUpdated,
                    object: nil,
                    userInfo: ["remaining": remaining]
                )
            }
        }

        guard (200...299).contains(http.statusCode) else {
            if let errObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let errMsg = errObj["error"] as? String, !errMsg.isEmpty {
                throw NSError(domain: "PopMac.AI", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: errMsg])
            }
            let errBody = String(data: data, encoding: .utf8) ?? ""
            throw NSError(
                domain: "PopMac.AI",
                code: http.statusCode,
                userInfo: [NSLocalizedDescriptionKey: "HTTP \(http.statusCode): \(String(errBody.prefix(180)))"]
            )
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any] else {
            throw NSError(domain: "PopMac.AI", code: -2, userInfo: [NSLocalizedDescriptionKey: "Unable to parse choices.message"])
        }

        let nextToken = http.value(forHTTPHeaderField: "X-PopMac-Tool-Loop-Token")
        let contentStr = (message["content"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if let rawCalls = message["tool_calls"] as? [[String: Any]], !rawCalls.isEmpty {
            let parsedCalls: [AIToolCallRequest] = rawCalls.compactMap { item in
                guard let id = item["id"] as? String,
                      let fn = item["function"] as? [String: Any],
                      let name = fn["name"] as? String else {
                    return nil
                }
                let args: String
                if let argStr = fn["arguments"] as? String {
                    args = argStr
                } else if let argObj = fn["arguments"],
                          JSONSerialization.isValidJSONObject(argObj),
                          let d = try? JSONSerialization.data(withJSONObject: argObj),
                          let s = String(data: d, encoding: .utf8) {
                    args = s
                } else {
                    args = "{}"
                }
                return AIToolCallRequest(id: id, name: name, argumentsJSON: args)
            }
            if !parsedCalls.isEmpty {
                return .toolCalls(parsedCalls, assistantContent: contentStr, loopToken: nextToken)
            }
        }

        return .text(contentStr, loopToken: nextToken)
    }

    private func buildTargetPrompt(_ target: AIAskTarget) -> String {
        var lines: [String] = [
            "Item: \(target.title)",
            "Category: \(target.category)"
        ]
        if let path = target.path, !path.isEmpty {
            lines.append("Path: \(path)")
        }
        if let size = target.sizeBytes, size > 0 {
            lines.append("Size: \(ByteFormatter.string(size))")
        }
        if !target.extraContext.isEmpty {
            lines.append("Context: \(target.extraContext)")
        }
        lines.append("Question: What is this for? \(target.kind.questionPhrase) \(target.kind.impactTitle)")
        return lines.joined(separator: "\n")
    }

    private func parseQuickAnswer(raw: String, isRemote: Bool, modelLabel: String) -> AIQuickAnswer {
        var verdict: AIDeleteVerdict = .caution
        var purpose = ""
        var impact = ""
        var advice = ""

        let lines = raw.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespaces) }
        for line in lines {
            let clean = line.replacingOccurrences(of: "**", with: "")
            let upper = clean.uppercased()
            if upper.hasPrefix("VERDICT:") {
                let v = String(clean.dropFirst("VERDICT:".count)).uppercased()
                if v.contains("SAFE") {
                    verdict = .safeToDelete
                } else if v.contains("KEEP") {
                    verdict = .keep
                } else {
                    verdict = .caution
                }
            } else if upper.hasPrefix("PURPOSE:") {
                purpose = String(clean.dropFirst("PURPOSE:".count)).trimmingCharacters(in: .whitespaces)
            } else if upper.hasPrefix("IMPACT:") {
                impact = String(clean.dropFirst("IMPACT:".count)).trimmingCharacters(in: .whitespaces)
            } else if upper.hasPrefix("ADVICE:") {
                advice = String(clean.dropFirst("ADVICE:".count)).trimmingCharacters(in: .whitespaces)
            }
        }

        if purpose.isEmpty { purpose = raw }
        return AIQuickAnswer(
            verdict: verdict,
            purpose: purpose,
            impact: impact.isEmpty ? raw : impact,
            advice: advice.isEmpty ? L10n.t("cleaner.heroSub") : advice,
            fullText: raw,
            isFromRemoteAI: isRemote,
            modelLabel: modelLabel
        )
    }

    private func localFallbackAnswer(for target: AIAskTarget, errorNote: String?) -> AIQuickAnswer {
        let combined = (target.title + " " + (target.path ?? "") + " " + target.category).lowercased()

        let verdict: AIDeleteVerdict
        let purpose: String
        let impact: String
        let advice: String

        if combined.contains("xcode") || combined.contains("deriveddata") || combined.contains("coresimulator") {
            verdict = .safeToDelete
            purpose = "Stores Xcode intermediate build artifacts (DerivedData), indexes, and simulator caches."
            impact = "Source code is untouched; the next Xcode build will perform a clean rebuild."
            advice = "Safe to clean when Xcode is not actively compiling."
        } else if combined.contains("brew") || combined.contains("node") || combined.contains("npm") || combined.contains("pnpm") || combined.contains("yarn") || combined.contains("go") || combined.contains("cargo") || combined.contains("pip") || combined.contains("gradle") {
            verdict = .safeToDelete
            purpose = "Package manager download archives and build caches used to speed up installs."
            impact = "Installed apps and projects are unaffected; future installs will re-download packages as needed."
            advice = "Safe to clean to reclaim gigabytes of SSD space."
        } else if combined.contains("browser") || combined.contains("chrome") || combined.contains("safari") || combined.contains("edge") {
            verdict = .safeToDelete
            purpose = "Cached web images, scripts, and media buffers stored by browsers."
            impact = "Bookmarks, passwords, and login sessions remain intact; websites re-cache on next visit."
            advice = "Safe to clean; quit browsers first for complete cleanup."
        } else if combined.contains("trash") || combined.contains(".trash") {
            verdict = .caution
            purpose = "Files previously deleted and waiting inside your macOS Trash."
            impact = "Emptying Trash permanently removes these items and cannot be undone."
            advice = "Inspect the item list carefully to verify no important files are inside before emptying."
        } else if combined.contains("launchagent") || combined.contains("launchdaemon") || target.kind == .disableStartup {
            verdict = .caution
            purpose = "macOS background launch definition (plist) triggered at login or boot."
            impact = "Disabling pauses background helpers or auto-updaters without deleting the app itself."
            advice = "Safe to disable if the signature is missing/invalid or you do not need background auto-start."
        } else if combined.contains("cache") || combined.contains("log") || combined.contains("saved application state") {
            verdict = .safeToDelete
            purpose = "Rebuildable macOS application caches, logs, or saved window state snapshots."
            impact = "macOS and apps regenerate these files automatically when needed."
            advice = "Safe to move to Trash."
        } else {
            verdict = .caution
            purpose = "Item at \(target.path ?? target.category)."
            impact = "Removing unknown files or stopping unfamiliar processes may affect running software."
            advice = "Configure an AI model (DeepSeek / OpenAI / Local Ollama) for deep path-specific analysis."
        }

        let prefix = errorNote.map { "\($0)\n\n" } ?? ""
        let full = "Verdict: \(target.kind.verdictLabel(for: verdict))\nPurpose: \(purpose)\nImpact: \(impact)\nAdvice: \(advice)"

        return AIQuickAnswer(
            verdict: verdict,
            purpose: prefix + purpose,
            impact: impact,
            advice: advice,
            fullText: full,
            isFromRemoteAI: false,
            modelLabel: "Built-in Local Knowledge"
        )
    }

    // MARK: - Batch AI Analysis & Smart Classification (Ports & Startup Items)

    private struct RawBatchItem: Decodable {
        let idx: Int
        let category: String
        let summary: String
        let advice: String?
    }

    private struct RawBatchEnvelope: Decodable {
        let items: [RawBatchItem]
    }

    func analyzePortsBatch(
        _ ports: [PortEntry],
        config: AIConfig
    ) async -> (annotations: [String: AIBatchAnnotation], usedLLM: Bool, errorNote: String?) {
        guard !ports.isEmpty else { return ([:], false, nil) }

        // Deduplicate by functional signature so LLM analyzes faster and stays within token limits
        var sigToIDs: [String: [String]] = [:]
        var uniqueEntries: [(sig: String, entry: PortEntry)] = []
        for p in ports {
            let sig = "\(p.port)|\(p.proto)|\(p.processName)|\(p.isExposedAllInterfaces ? "*" : "local")|\(p.executablePath)"
            if sigToIDs[sig] == nil {
                uniqueEntries.append((sig, p))
                sigToIDs[sig] = [p.id]
            } else {
                sigToIDs[sig]?.append(p.id)
            }
        }

        var result: [String: AIBatchAnnotation] = [:]
        var usedLLM = false
        var errorNote: String? = nil

        if config.isReadyForRemoteCall {
            let langName = L10n.current.aiResponseLanguageInstruction
            let chunkSize = 80
            for start in stride(from: 0, to: uniqueEntries.count, by: chunkSize) {
                let end = min(start + chunkSize, uniqueEntries.count)
                let slice = Array(uniqueEntries[start..<end])

                let lines = slice.enumerated().map { offset, pair -> String in
                    let p = pair.entry
                    let prot = PathSafetyGuard.isProtectedProcess(pid: p.pid, name: p.processName, path: p.executablePath)
                    return "[\(offset)] port=\(p.port) proto=\(p.proto) state=\(p.state) proc=\(p.processName) exposed=\(p.isExposedAllInterfaces) protected=\(prot) addr=\(p.localAddress) path=\(p.executablePath.isEmpty ? "unknown" : p.executablePath)"
                }.joined(separator: "\n")

                let sysPrompt = """
                You are a macOS networking & security expert inside PopMac.
                Analyze every listening/active port below and classify each into EXACTLY ONE category:
                - "dangerous": suspicious path (/tmp, unknown unsigned daemon) or risky unexpected exposure on all interfaces
                - "system": core macOS system service that MUST NOT be killed (ControlCenter, rapportd, mDNSResponder, AirPlay, launchd, etc.)
                - "devTool": developer/engineering tools, local servers, databases, debuggers, proxies (node, adb, Apifox, docker, redis, mysql, python, go, java, IDE helpers)
                - "commonApp": normal daily user apps (Chrome, WeChat, DingTalk, Spotify, Electron apps, cloud drives)
                - "closable": idle/optional/redundant background listeners that are safe to release when unused

                Always write `summary` and `advice` in \(langName).
                Keep `summary` concise (10-24 words/chars explaining exact purpose) and `advice` ultra-short (4-10 words/chars).
                Return STRICT JSON ONLY (no markdown prose):
                {"items":[{"idx":0,"category":"devTool","summary":"...","advice":"..."}]}
                """

                do {
                    let raw = try await callChatCompletion(
                        config: config,
                        messages: [
                            ["role": "system", "content": sysPrompt],
                            ["role": "user", "content": lines]
                        ],
                        temperature: 0.15,
                        maxTokens: 4096,
                        timeout: 60
                    )
                    let parsed = Self.parseBatchJSON(raw)
                    if !parsed.isEmpty {
                        usedLLM = true
                        for item in parsed where item.idx >= 0 && item.idx < slice.count {
                            let sig = slice[item.idx].sig
                            let cat = AIItemCategory.parse(item.category)
                            for id in sigToIDs[sig] ?? [] {
                                result[id] = AIBatchAnnotation(
                                    itemID: id,
                                    category: cat,
                                    summary: item.summary.trimmingCharacters(in: .whitespacesAndNewlines),
                                    advice: (item.advice ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
                                    isFromLLM: true
                                )
                            }
                        }
                    }
                } catch {
                    errorNote = error.localizedDescription
                }
            }
        }

        // Fill any missing items (or full offline mode) with built-in smart local rules
        for p in ports where result[p.id] == nil {
            result[p.id] = Self.localAnalyzePort(p)
        }

        return (result, usedLLM, errorNote)
    }

    func analyzeStartupItemsBatch(
        _ items: [StartupItem],
        config: AIConfig
    ) async -> (annotations: [String: AIBatchAnnotation], usedLLM: Bool, errorNote: String?) {
        guard !items.isEmpty else { return ([:], false, nil) }

        var result: [String: AIBatchAnnotation] = [:]
        var usedLLM = false
        var errorNote: String? = nil

        if config.isReadyForRemoteCall {
            let langName = L10n.current.aiResponseLanguageInstruction
            let chunkSize = 80
            for start in stride(from: 0, to: items.count, by: chunkSize) {
                let end = min(start + chunkSize, items.count)
                let slice = Array(items[start..<end])

                let lines = slice.enumerated().map { offset, item -> String in
                    "[\(offset)] name=\(item.displayName) label=\(item.label) domain=\(item.domain.rawValue) enabled=\(item.isEnabled) sign=\(item.codeSign.rawValue) signer=\(item.signerAuthority ?? "none") path=\(item.programPath.isEmpty ? item.plistPath : item.programPath)"
                }.joined(separator: "\n")

                let sysPrompt = """
                You are a macOS LaunchAgents/LaunchDaemons & security expert inside PopMac.
                Analyze every startup item below and classify each into EXACTLY ONE category:
                - "dangerous": suspicious unsigned/invalid binary, /tmp script, adware, or unknown persistence mechanism
                - "system": essential macOS/Apple system or hardware/security driver that MUST NOT be disabled
                - "devTool": developer/engineering daemons, local HTTP/web scripts, Docker, Homebrew, IDE/SDK helpers
                - "commonApp": regular user apps (cloud drives, chat apps, productivity tools, VPNs, input methods)
                - "closable": broken/missing binaries (e.g. legacy Google Keystone leftovers), auto-updaters, or optional background helpers safe to disable

                Always write `summary` and `advice` in \(langName).
                Keep `summary` concise (10-24 words/chars explaining exact purpose) and `advice` ultra-short (4-10 words/chars).
                Return STRICT JSON ONLY (no markdown prose):
                {"items":[{"idx":0,"category":"closable","summary":"...","advice":"..."}]}
                """

                do {
                    let raw = try await callChatCompletion(
                        config: config,
                        messages: [
                            ["role": "system", "content": sysPrompt],
                            ["role": "user", "content": lines]
                        ],
                        temperature: 0.15,
                        maxTokens: 4096,
                        timeout: 60
                    )
                    let parsed = Self.parseBatchJSON(raw)
                    if !parsed.isEmpty {
                        usedLLM = true
                        for entry in parsed where entry.idx >= 0 && entry.idx < slice.count {
                            let target = slice[entry.idx]
                            let cat = AIItemCategory.parse(entry.category)
                            result[target.id] = AIBatchAnnotation(
                                itemID: target.id,
                                category: cat,
                                summary: entry.summary.trimmingCharacters(in: .whitespacesAndNewlines),
                                advice: (entry.advice ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
                                isFromLLM: true
                            )
                        }
                    }
                } catch {
                    errorNote = error.localizedDescription
                }
            }
        }

        // Fill any missing items (or full offline mode) with built-in smart local rules
        for item in items where result[item.id] == nil {
            result[item.id] = Self.localAnalyzeStartup(item)
        }

        return (result, usedLLM, errorNote)
    }

    /// Batch analyzes Junk Cleaner detail items in 1 single LLM call (top 60 largest items by size,
    /// covering ~98%+ of total bytes, with instant built-in rule coverage for any remaining small tail items).
    func analyzeJunkItemsBatch(
        category: JunkCategory,
        config: AIConfig
    ) async -> (annotations: [String: AIBatchAnnotation], usedLLM: Bool, errorNote: String?) {
        let items = category.items
        guard !items.isEmpty else { return ([:], false, nil) }

        var result: [String: AIBatchAnnotation] = [:]
        var usedLLM = false
        var errorNote: String? = nil

        if config.isReadyForRemoteCall {
            let langName = L10n.current.aiResponseLanguageInstruction
            let topSlice = Array(items.prefix(60))
            let lines = topSlice.enumerated().map { offset, item -> String in
                "[\(offset)] name=\(item.name) size=\(ByteFormatter.string(item.size)) dir=\(item.isDirectory) path=\(item.path)"
            }.joined(separator: "\n")

            let sysPrompt = """
            You are a macOS disk-cleaning expert inside PopMac.
            The user is inspecting "\(category.localizedTitle)" (\(category.localizedSubtitle)).
            Analyze each file/folder below, identify WHICH app or tool owns it and WHAT it stores, and classify each into EXACTLY ONE category:
            - "closable": completely safe to delete (updater downloads, old logs, temporary web/media caches that auto-rebuild)
            - "devTool": developer/IDE/package-manager/Docker/build caches (safe to delete for huge space, next build re-downloads)
            - "commonApp": regular desktop app cache/render files (e.g. CapCut/Jianying com.lemon.lvpro, Chrome, WeChat, Trae, Sublime, browsers)
            - "dangerous": needs manual caution before deleting (Trash contents, user downloads, local databases/user data)
            - "system": important macOS/auth/active session data better kept unless troubleshooting

            Always write `summary` and `advice` in \(langName).
            Keep `summary` concise (10-26 chars/words naming the exact app & purpose) and `advice` ultra-short (4-10 chars/words).
            Return STRICT JSON ONLY (no markdown prose):
            {"items":[{"idx":0,"category":"commonApp","summary":"...","advice":"..."}]}
            """

            do {
                let raw = try await callChatCompletion(
                    config: config,
                    messages: [
                        ["role": "system", "content": sysPrompt],
                        ["role": "user", "content": lines]
                    ],
                    temperature: 0.15,
                    maxTokens: 4096,
                    timeout: 60
                )
                let parsed = Self.parseBatchJSON(raw)
                if !parsed.isEmpty {
                    usedLLM = true
                    for entry in parsed where entry.idx >= 0 && entry.idx < topSlice.count {
                        let target = topSlice[entry.idx]
                        let cat = AIItemCategory.parse(entry.category)
                        result[target.path] = AIBatchAnnotation(
                            itemID: target.path,
                            category: cat,
                            summary: entry.summary.trimmingCharacters(in: .whitespacesAndNewlines),
                            advice: (entry.advice ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
                            isFromLLM: true
                        )
                    }
                }
            } catch {
                errorNote = error.localizedDescription
            }
        }

        for item in items where result[item.path] == nil {
            result[item.path] = Self.localAnalyzeJunkItem(item, category: category)
        }

        return (result, usedLLM, errorNote)
    }

    /// Batch analyzes top resource-consuming active processes in 1 single LLM call (deduplicated by name+path).
    func analyzeProcessesBatch(
        _ processes: [ProcessItem],
        config: AIConfig
    ) async -> (annotations: [String: AIBatchAnnotation], usedLLM: Bool, errorNote: String?) {
        guard !processes.isEmpty else { return ([:], false, nil) }

        // Deduplicate by (name + executablePath) while preserving highest CPU/RAM representative
        var seen = Set<String>()
        var uniqueProcs: [ProcessItem] = []
        for p in processes {
            if seen.insert(p.aiAnnotationKey).inserted {
                uniqueProcs.append(p)
            }
            if uniqueProcs.count >= 65 { break }
        }

        var result: [String: AIBatchAnnotation] = [:]
        var usedLLM = false
        var errorNote: String? = nil

        if config.isReadyForRemoteCall {
            let langName = L10n.current.aiResponseLanguageInstruction
            let lines = uniqueProcs.enumerated().map { offset, p -> String in
                "[\(offset)] name=\(p.name) cpu=\(String(format: "%.1f%%", p.cpuPercent)) mem=\(ByteFormatter.memoryString(p.memoryBytes)) protected=\(p.isSystemProtected) path=\(p.executablePath.isEmpty ? "unknown" : p.executablePath)"
            }.joined(separator: "\n")

            let sysPrompt = """
            You are a macOS performance & security expert inside PopMac.
            Analyze every active macOS process below and classify each into EXACTLY ONE category:
            - "dangerous": suspicious path (/tmp, /Downloads, unknown crypto miner or adware-like background process)
            - "system": core macOS system daemon/service that MUST NOT be terminated (WindowServer, kernel_task, launchd, Dock, Finder, CoreServices, etc.)
            - "devTool": developer/engineering tools, IDEs, compilers, Node/Python/Java/Go/Docker/ADB/proxies
            - "commonApp": normal daily desktop apps and their helpers (Chrome, Safari, WeChat, DingTalk, Electron apps, media/office tools)
            - "closable": heavy or idle background helpers, updaters, or redundant processes safe to quit to free CPU/RAM

            Always write `summary` and `advice` in \(langName).
            Keep `summary` concise (10-24 chars/words explaining exact role) and `advice` ultra-short (4-10 chars/words).
            Return STRICT JSON ONLY (no markdown prose):
            {"items":[{"idx":0,"category":"commonApp","summary":"...","advice":"..."}]}
            """

            do {
                let raw = try await callChatCompletion(
                    config: config,
                    messages: [
                        ["role": "system", "content": sysPrompt],
                        ["role": "user", "content": lines]
                    ],
                    temperature: 0.15,
                    maxTokens: 4096,
                    timeout: 60
                )
                let parsed = Self.parseBatchJSON(raw)
                if !parsed.isEmpty {
                    usedLLM = true
                    for entry in parsed where entry.idx >= 0 && entry.idx < uniqueProcs.count {
                        let target = uniqueProcs[entry.idx]
                        let cat = AIItemCategory.parse(entry.category)
                        result[target.aiAnnotationKey] = AIBatchAnnotation(
                            itemID: target.aiAnnotationKey,
                            category: cat,
                            summary: entry.summary.trimmingCharacters(in: .whitespacesAndNewlines),
                            advice: (entry.advice ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
                            isFromLLM: true
                        )
                    }
                }
            } catch {
                errorNote = error.localizedDescription
            }
        }

        for p in uniqueProcs where result[p.aiAnnotationKey] == nil {
            result[p.aiAnnotationKey] = Self.localAnalyzeProcess(p)
        }

        return (result, usedLLM, errorNote)
    }

    private static func localAnalyzeProcess(_ p: ProcessItem) -> AIBatchAnnotation {
        let isZH = L10n.current == .zhHans || L10n.current == .zhHant
        let name = p.name.lowercased()
        let path = p.executablePath.lowercased()

        if path.hasPrefix("/tmp/") || path.hasPrefix("/private/tmp/") || path.contains("/downloads/") {
            return AIBatchAnnotation(
                itemID: p.aiAnnotationKey, category: .dangerous,
                summary: isZH ? "运行于临时或下载目录的可疑后台进程" : "Suspicious process running from temporary/downloads path",
                advice: isZH ? "建议核实来源或结束" : "Verify or terminate",
                isFromLLM: false
            )
        }

        if p.isSystemProtected || path.hasPrefix("/system/") || path.hasPrefix("/usr/libexec/") || path.hasPrefix("/usr/sbin/") {
            let desc: String
            if name.contains("windowserver") {
                desc = isZH ? "macOS 图形界面合成与窗口渲染核心" : "macOS display compositor & window renderer"
            } else if name.contains("mds") || name.contains("spotlight") {
                desc = isZH ? "Spotlight 聚焦搜索文件索引服务" : "Spotlight file search indexing daemon"
            } else if name.contains("kernel") {
                desc = isZH ? "macOS 操作系统内核核心任务" : "macOS operating system kernel core"
            } else {
                desc = isZH ? "macOS 系统核心守护进程（\(p.name)）" : "macOS core system daemon (\(p.name))"
            }
            return AIBatchAnnotation(
                itemID: p.aiAnnotationKey, category: .system,
                summary: desc,
                advice: isZH ? "系统核心不可关" : "Do not quit",
                isFromLLM: false
            )
        }

        if name.contains("node") || name.contains("python") || name.contains("java") || name.contains("go") || name.contains("docker") || name.contains("xcode") || name.contains("swift") || name.contains("clang") || name.contains("adb") || name.contains("cursor") || name.contains("trae") || name.contains("code") || name.contains("antigravity") || name.contains("apifox") || name.contains("jetbrains") || name.contains("idea") {
            return AIBatchAnnotation(
                itemID: p.aiAnnotationKey, category: .devTool,
                summary: isZH ? "开发工具、IDE 或本地运行环境进程（\(p.name)）" : "Developer IDE, toolchain or local runtime (\(p.name))",
                advice: isZH ? "不用时可关闭省内存" : "Safe to quit when idle",
                isFromLLM: false
            )
        }

        if name.contains("updater") || name.contains("keystone") || name.contains("crashpad") {
            return AIBatchAnnotation(
                itemID: p.aiAnnotationKey, category: .closable,
                summary: isZH ? "软件后台更新或崩溃上报辅助进程" : "Background auto-updater or crash reporter helper",
                advice: isZH ? "可按需关闭释放资源" : "Optional; safe to quit",
                isFromLLM: false
            )
        }

        if path.hasPrefix("/applications/") || name.contains("chrome") || name.contains("safari") || name.contains("wechat") || name.contains("dingtalk") || name.contains("lark") || name.contains("feishu") || name.contains("electron") {
            return AIBatchAnnotation(
                itemID: p.aiAnnotationKey, category: .commonApp,
                summary: isZH ? "桌面常用应用及其渲染/辅助进程（\(p.name)）" : "Desktop app or renderer helper (\(p.name))",
                advice: isZH ? "正常使用中按需保留" : "Keep while using app",
                isFromLLM: false
            )
        }

        return AIBatchAnnotation(
            itemID: p.aiAnnotationKey, category: .closable,
            summary: isZH ? "第三方后台活动进程（\(p.name)）" : "Third-party active background process (\(p.name))",
            advice: isZH ? "如高占用且不用可关" : "Quit if idle & heavy",
            isFromLLM: false
        )
    }

    // MARK: - Activity Log AI Summary Report

    func generateActivityLogReport(
        entries: [ActivityLogEntry],
        telemetry: TelemetrySnapshot,
        config: AIConfig
    ) async -> ActivityLogAIReport {
        let totalFreed = entries.reduce(Int64(0)) { $0 + $1.bytesFreed }
        let successCount = entries.filter(\.succeeded).count
        let failedCount = entries.count - successCount

        // Aggregate per module
        var modCount: [String: Int] = [:]
        var modBytes: [String: Int64] = [:]
        for e in entries {
            modCount[e.module, default: 0] += 1
            modBytes[e.module, default: 0] += e.bytesFreed
        }
        let breakdownLines = modCount.keys.sorted().map { mod in
            "- \(mod): \(modCount[mod] ?? 0) ops, freed \(ByteFormatter.string(modBytes[mod] ?? 0))"
        }.joined(separator: "\n")

        let topFreed = entries
            .filter { $0.bytesFreed > 0 }
            .sorted { $0.bytesFreed > $1.bytesFreed }
            .prefix(15)
            .map { "- [\($0.module)] \($0.action) \($0.target) (+\(ByteFormatter.string($0.bytesFreed)))" }
            .joined(separator: "\n")

        let recentNonFile = entries
            .filter { $0.bytesFreed == 0 }
            .prefix(20)
            .map { "- [\($0.module)] \($0.action) \($0.target) \($0.note) ok=\($0.succeeded)" }
            .joined(separator: "\n")

        let failedSample = entries
            .filter { !$0.succeeded }
            .prefix(10)
            .map { "- [\($0.module)] \($0.action) \($0.target) error=\($0.note)" }
            .joined(separator: "\n")

        if config.isReadyForRemoteCall {
            let langName = L10n.current.aiResponseLanguageInstruction
            let sysPrompt = """
            You are PopMac's macOS maintenance analyst.
            Generate a crisp, structured, visually scannable Markdown maintenance summary report based strictly on the provided activity log data and current Mac disk/memory telemetry.
            Always write the ENTIRE report in \(langName).
            Structure the report with these 4 concise sections (using ## headings and short bullets, no fluff):
            1. Overview & Space Reclaimed
            2. Key Highlights (largest cleaned items, uninstalled apps, released ports / terminated processes)
            3. Safety & Recovery Notes (mention Trash reversibility and highlight any failed items if present)
            4. Practical Next-Step Maintenance Advice (2-3 actionable tips tailored to the user's current free SSD space & activity)
            """

            let userPrompt = """
            Mac Live Health:
            - SSD Used: \(ByteFormatter.string(telemetry.diskUsedBytes)) / \(ByteFormatter.string(telemetry.diskTotalBytes)) (Available: \(ByteFormatter.string(telemetry.diskAvailableBytes)))
            - RAM Usage: \(String(format: "%.1f%%", telemetry.memoryPercent)) (Swap: \(ByteFormatter.memoryString(telemetry.swapUsedBytes)))

            Activity Log Stats:
            - Total operations: \(entries.count) (Succeeded: \(successCount), Failed: \(failedCount))
            - Total space reclaimed: \(ByteFormatter.string(totalFreed))

            Module Breakdown:
            \(breakdownLines.isEmpty ? "None" : breakdownLines)

            Top Space-Reclaiming Items:
            \(topFreed.isEmpty ? "None" : topFreed)

            Recent Process / Port / Startup Actions:
            \(recentNonFile.isEmpty ? "None" : recentNonFile)

            Failed / Skipped Items:
            \(failedSample.isEmpty ? "None" : failedSample)
            """

            do {
                let md = try await callChatCompletion(
                    config: config,
                    messages: [
                        ["role": "system", "content": sysPrompt],
                        ["role": "user", "content": userPrompt]
                    ],
                    temperature: 0.3,
                    maxTokens: 2200,
                    timeout: 50
                )
                return ActivityLogAIReport(
                    markdown: md,
                    generatedAt: Date(),
                    entryCount: entries.count,
                    totalFreedBytes: totalFreed,
                    successCount: successCount,
                    failedCount: failedCount,
                    modelLabel: "\(config.provider.localizedName) · \(config.model)",
                    isFromLLM: true
                )
            } catch {
                return Self.localActivityLogReport(
                    entries: entries,
                    telemetry: telemetry,
                    totalFreed: totalFreed,
                    successCount: successCount,
                    failedCount: failedCount,
                    modCount: modCount,
                    modBytes: modBytes,
                    errorNote: error.localizedDescription
                )
            }
        }

        return Self.localActivityLogReport(
            entries: entries,
            telemetry: telemetry,
            totalFreed: totalFreed,
            successCount: successCount,
            failedCount: failedCount,
            modCount: modCount,
            modBytes: modBytes,
            errorNote: nil
        )
    }

    private static func localActivityLogReport(
        entries: [ActivityLogEntry],
        telemetry: TelemetrySnapshot,
        totalFreed: Int64,
        successCount: Int,
        failedCount: Int,
        modCount: [String: Int],
        modBytes: [String: Int64],
        errorNote: String?
    ) -> ActivityLogAIReport {
        let isZH = L10n.current == .zhHans || L10n.current == .zhHant
        let rate = entries.isEmpty ? 100 : Int((Double(successCount) / Double(entries.count) * 100).rounded())
        let topItems = entries
            .filter { $0.bytesFreed > 0 }
            .sorted { $0.bytesFreed > $1.bytesFreed }
            .prefix(5)

        var lines: [String] = []
        if let err = errorNote {
            lines.append("> Note: Remote AI unavailable (\(err)). Generated with built-in analyzer.\n")
        }

        if isZH {
            lines.append("## 📊 维护总览")
            lines.append("- 共记录 **\(entries.count)** 次操作，成功 **\(successCount)** 次（成功率 **\(rate)%**），失败/跳过 **\(failedCount)** 次。")
            lines.append("- 累计释放磁盘空间 **\(ByteFormatter.string(totalFreed))**，当前磁盘剩余可用 **\(ByteFormatter.string(telemetry.diskAvailableBytes))**。")
            lines.append("")
            lines.append("## ✨ 重点成果")
            for mod in modCount.keys.sorted() {
                let c = modCount[mod] ?? 0
                let b = modBytes[mod] ?? 0
                lines.append("- **\(mod)**：执行 \(c) 次" + (b > 0 ? "，释放 **\(ByteFormatter.string(b))**" : ""))
            }
            if !topItems.isEmpty {
                lines.append("")
                lines.append("### 释放空间最大的清理项")
                for item in topItems {
                    lines.append("- `\(item.target)`（+\(ByteFormatter.string(item.bytesFreed))）")
                }
            }
            lines.append("")
            lines.append("## 🛡️ 安全与回滚提示")
            lines.append("- PopMac 默认将清理的文件安全移入 **macOS 废纸篓**，如发现个别缓存或文件需要找回，可在清空废纸篓前直接右键还原。")
            if failedCount > 0 {
                lines.append("- 有 **\(failedCount)** 项因系统权限或文件正被占用被自动跳过，属于正常安全保护。")
            }
            lines.append("")
            lines.append("## 💡 后续保养建议")
            if telemetry.diskAvailableBytes < 30_000_000_000 {
                lines.append("- 当前可用空间低于 30 GB，建议检查「废纸篓」是否已清空，并在「大文件清理」中排查旧镜像与录像文件。")
            } else {
                lines.append("- 磁盘健康状况良好，建议每 2–4 周运行一次垃圾扫描与开发缓存清理，保持系统流畅。")
            }
            lines.append("- 在「设置」中配置大模型 API Key（如 DeepSeek / OpenAI / 本地 Ollama）可生成更深入的个性化分析报告。")
        } else {
            lines.append("## 📊 Maintenance Overview")
            lines.append("- Recorded **\(entries.count)** actions (**\(successCount)** succeeded / **\(rate)%**, **\(failedCount)** skipped).")
            lines.append("- Reclaimed **\(ByteFormatter.string(totalFreed))** in total; current SSD free space is **\(ByteFormatter.string(telemetry.diskAvailableBytes))**.")
            lines.append("")
            lines.append("## ✨ Highlights")
            for mod in modCount.keys.sorted() {
                let c = modCount[mod] ?? 0
                let b = modBytes[mod] ?? 0
                lines.append("- **\(mod)**: \(c) actions" + (b > 0 ? ", freed **\(ByteFormatter.string(b))**" : ""))
            }
            if !topItems.isEmpty {
                lines.append("")
                lines.append("### Top Space-Reclaiming Items")
                for item in topItems {
                    lines.append("- `\(item.target)` (+\(ByteFormatter.string(item.bytesFreed)))")
                }
            }
            lines.append("")
            lines.append("## 🛡️ Safety & Recovery")
            lines.append("- Removed items are safely moved to **macOS Trash** by default, so you can restore anything before emptying Trash.")
            lines.append("")
            lines.append("## 💡 Next-Step Recommendations")
            if telemetry.diskAvailableBytes < 30_000_000_000 {
                lines.append("- Available SSD space is under 30 GB — empty Trash when ready and inspect Large Files for old installers or archives.")
            } else {
                lines.append("- Storage headroom looks healthy. Run Junk Cleaner every few weeks to keep developer & app caches trim.")
            }
        }

        return ActivityLogAIReport(
            markdown: lines.joined(separator: "\n"),
            generatedAt: Date(),
            entryCount: entries.count,
            totalFreedBytes: totalFreed,
            successCount: successCount,
            failedCount: failedCount,
            modelLabel: L10n.t("ai.batchSourceLocal"),
            isFromLLM: false
        )
    }

    private static func localAnalyzeJunkItem(_ item: JunkItem, category: JunkCategory) -> AIBatchAnnotation {
        let isZH = L10n.current == .zhHans || L10n.current == .zhHant
        let lower = (item.name + " " + item.path).lowercased()

        if lower.contains("updater") || lower.contains("shipit") || lower.contains("update") {
            return AIBatchAnnotation(
                itemID: item.path, category: .closable,
                summary: isZH ? "应用自动更新下载的安装包缓存（\(item.name)）" : "Downloaded app auto-updater cache (\(item.name))",
                advice: isZH ? "更新完后放心删" : "Safe to delete",
                isFromLLM: false
            )
        }
        if lower.contains("com.lemon.lvpro") || lower.contains("jianying") || lower.contains("capcut") {
            return AIBatchAnnotation(
                itemID: item.path, category: .commonApp,
                summary: isZH ? "剪映专业版视频渲染与预览缓存" : "CapCut / Jianying video render & preview cache",
                advice: isZH ? "剪完项目可安全清理" : "Clean after export",
                isFromLLM: false
            )
        }
        if lower.contains("pnpm") || lower.contains("npm") || lower.contains("yarn") || lower.contains("pip") || lower.contains("gradle") || lower.contains("cargo") || lower.contains("homebrew") || lower.contains("go-build") || lower.contains("cocoapods") || lower.contains("docker") || lower.contains("xcode") || lower.contains("trae") || lower.contains("cursor") || lower.contains("vscode") || lower.contains("sublime") || lower.contains("jetbrains") || lower.contains("antigravity") {
            return AIBatchAnnotation(
                itemID: item.path, category: .devTool,
                summary: isZH ? "开发工具 / 依赖包构建缓存（\(item.name)）" : "Developer tool / package manager cache (\(item.name))",
                advice: isZH ? "可删，下次构建自动重建" : "Safe; rebuilds on demand",
                isFromLLM: false
            )
        }
        if lower.contains(".trash") || category.id == "trash" {
            return AIBatchAnnotation(
                itemID: item.path, category: .dangerous,
                summary: isZH ? "废纸篓内待删除文件，清空后不可恢复" : "Item inside Trash; emptying is permanent",
                advice: isZH ? "确认不再需要再清理" : "Verify before emptying",
                isFromLLM: false
            )
        }
        if lower.contains("com.apple.") {
            return AIBatchAnnotation(
                itemID: item.path, category: .closable,
                summary: isZH ? "Apple 系统应用临时缓存（\(item.name)）" : "Apple built-in app temporary cache (\(item.name))",
                advice: isZH ? "系统会自动重建，可清理" : "Auto-rebuilds safely",
                isFromLLM: false
            )
        }
        if lower.contains("browser") || lower.contains("chrome") || lower.contains("safari") || lower.contains("firefox") || lower.contains("edge") || lower.contains("electron") {
            return AIBatchAnnotation(
                itemID: item.path, category: .commonApp,
                summary: isZH ? "浏览器或客户端网页/资源缓存（\(item.name)）" : "Browser / web client cache (\(item.name))",
                advice: isZH ? "不影响登录态，可放心清" : "Safe; keeps logins",
                isFromLLM: false
            )
        }
        return AIBatchAnnotation(
            itemID: item.path, category: .closable,
            summary: isZH ? "\(category.localizedTitle) 下的应用临时缓存（\(item.name)）" : "Rebuildable app cache under \(category.localizedTitle)",
            advice: isZH ? "通常可安全移入废纸篓" : "Usually safe to trash",
            isFromLLM: false
        )
    }

    private static func parseBatchJSON(_ raw: String) -> [RawBatchItem] {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            let lines = cleaned.components(separatedBy: .newlines)
            if lines.count >= 2 {
                cleaned = lines.dropFirst().dropLast(lines.last?.trimmingCharacters(in: .whitespaces).hasPrefix("```") == true ? 1 : 0).joined(separator: "\n")
            }
        }

        if let data = cleaned.data(using: .utf8),
           let env = try? JSONDecoder().decode(RawBatchEnvelope.self, from: data) {
            return env.items
        }
        if let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") {
            let sub = String(cleaned[start...end])
            if let data = sub.data(using: .utf8),
               let env = try? JSONDecoder().decode(RawBatchEnvelope.self, from: data) {
                return env.items
            }
        }
        if let start = cleaned.firstIndex(of: "["), let end = cleaned.lastIndex(of: "]") {
            let sub = String(cleaned[start...end])
            if let data = sub.data(using: .utf8),
               let arr = try? JSONDecoder().decode([RawBatchItem].self, from: data) {
                return arr
            }
        }
        return []
    }

    private static func localAnalyzePort(_ p: PortEntry) -> AIBatchAnnotation {
        let isZH = L10n.current == .zhHans || L10n.current == .zhHant
        let proc = p.processName.lowercased()
        let path = p.executablePath.lowercased()
        let isProtected = PathSafetyGuard.isProtectedProcess(pid: p.pid, name: p.processName, path: p.executablePath)

        // 1. Suspicious / Dangerous
        if path.hasPrefix("/tmp/") || path.hasPrefix("/private/tmp/") || path.contains("/downloads/") {
            return AIBatchAnnotation(
                itemID: p.id, category: .dangerous,
                summary: isZH ? "位于临时或下载目录的可疑进程监听端口" : "Suspicious process listening from temporary/downloads folder",
                advice: isZH ? "建议核实来源或立即释放" : "Verify origin or terminate",
                isFromLLM: false
            )
        }
        if p.isExposedAllInterfaces && [3306, 5432, 6379, 27017, 9200, 2375].contains(p.port) {
            return AIBatchAnnotation(
                itemID: p.id, category: .dangerous,
                summary: isZH ? "数据库/中间件端口对全网段暴露（存在未授权访问风险）" : "Database/service port exposed on all network interfaces",
                advice: isZH ? "建议改为仅绑定 127.0.0.1" : "Bind to 127.0.0.1 only",
                isFromLLM: false
            )
        }

        // 2. macOS System Core
        if isProtected || path.hasPrefix("/system/") || path.hasPrefix("/usr/libexec/") || proc.contains("controlce") || proc.contains("rapportd") || proc.contains("mdns") || proc.contains("sharingd") || proc.contains("identitys") {
            let desc: String
            if proc.contains("controlce") && (p.port == 5000 || p.port == 7000) {
                desc = isZH ? "macOS 控制中心隔空播放（AirPlay）接收服务" : "macOS Control Center AirPlay Receiver service"
            } else if proc.contains("rapportd") {
                desc = isZH ? "Apple 连续互通 / 接力与隔空投送后台服务" : "Apple Continuity, Handoff & AirDrop daemon"
            } else if proc.contains("mdns") {
                desc = isZH ? "macOS Bonjour 局域网设备发现与 DNS 解析" : "macOS Bonjour local discovery & DNS resolver"
            } else {
                desc = isZH ? "macOS 系统受保护核心网络服务" : "Protected macOS core system network service"
            }
            return AIBatchAnnotation(
                itemID: p.id, category: .system,
                summary: desc,
                advice: isZH ? "系统核心不可关" : "Do not stop",
                isFromLLM: false
            )
        }

        // 3. Dev / Engineering Tools
        if proc.contains("adb") || proc.contains("node") || proc.contains("apifox") || proc.contains("python") || proc.contains("java") || proc.contains("go") || proc.contains("docker") || proc.contains("nginx") || proc.contains("redis") || proc.contains("mysql") || proc.contains("postgres") || proc.contains("vite") || proc.contains("code") || proc.contains("cursor") || proc.contains("antigravity") || p.devTag != nil {
            let desc: String
            if proc.contains("adb") {
                desc = isZH ? "Android Debug Bridge（ADB）设备调试守护进程" : "Android Debug Bridge (ADB) device debugging server"
            } else if proc.contains("apifox") {
                desc = isZH ? "Apifox 本地接口调试与 Mock 服务" : "Apifox local API debugging & mock server"
            } else if proc.contains("node") {
                desc = isZH ? "Node.js 本地开发服务器或前端热更新服务" : "Node.js local development or hot-reload server"
            } else if proc.contains("docker") {
                desc = isZH ? "Docker 容器引擎端口转发服务" : "Docker container engine port forwarding"
            } else {
                desc = isZH ? "本地开发调试或工程工具服务" : "Local development or engineering tool listener"
            }
            return AIBatchAnnotation(
                itemID: p.id, category: .devTool,
                summary: desc,
                advice: isZH ? "开发不用时可释放" : "Safe to stop when idle",
                isFromLLM: false
            )
        }

        // 4. Common Desktop Apps
        if path.hasPrefix("/applications/") || proc.contains("google") || proc.contains("chrome") || proc.contains("wechat") || proc.contains("dingtalk") || proc.contains("spotify") || proc.contains("clash") || proc.contains("surge") {
            let desc: String
            if proc.contains("google") || proc.contains("chrome") {
                desc = isZH ? "Chrome 浏览器局域网投屏（mDNS/Cast）服务" : "Chrome browser local Cast / mDNS discovery"
            } else if proc.contains("clash") || proc.contains("surge") || proc.contains("mihomo") {
                desc = isZH ? "本地网络代理客户端监听端口" : "Local network proxy listener"
            } else {
                desc = isZH ? "桌面常用应用（\(p.processName)）本地通信服务" : "Desktop app (\(p.processName)) local network service"
            }
            return AIBatchAnnotation(
                itemID: p.id, category: .commonApp,
                summary: desc,
                advice: isZH ? "正常应用按需保留" : "Keep while using app",
                isFromLLM: false
            )
        }

        return AIBatchAnnotation(
            itemID: p.id, category: .closable,
            summary: isZH ? "第三方后台进程（\(p.processName)）监听端口 \(p.port)" : "Background process (\(p.processName)) listening on port \(p.port)",
            advice: isZH ? "若未使用可安全释放" : "Safe to release if unused",
            isFromLLM: false
        )
    }

    private static func localAnalyzeStartup(_ item: StartupItem) -> AIBatchAnnotation {
        let isZH = L10n.current == .zhHans || L10n.current == .zhHant
        let label = item.label.lowercased()
        let path = item.programPath.lowercased()

        if item.codeSign == .missingBinary {
            return AIBatchAnnotation(
                itemID: item.id, category: .closable,
                summary: isZH ? "目标程序已缺失的残留启动项（如旧版卸载残留）" : "Orphaned startup item whose binary no longer exists",
                advice: isZH ? "建议直接关闭" : "Safe to disable",
                isFromLLM: false
            )
        }

        if item.codeSign == .invalid || path.hasPrefix("/tmp/") || path.hasPrefix("/private/tmp/") {
            return AIBatchAnnotation(
                itemID: item.id, category: .dangerous,
                summary: isZH ? "签名异常或位于临时目录的自启动项，存在安全隐患" : "Invalid signature or temporary-path startup item",
                advice: isZH ? "强烈建议排查或关闭" : "Inspect & disable",
                isFromLLM: false
            )
        }

        if label.hasPrefix("com.apple.") || path.hasPrefix("/system/") {
            return AIBatchAnnotation(
                itemID: item.id, category: .system,
                summary: isZH ? "macOS 官方系统守护进程" : "macOS built-in system daemon",
                advice: isZH ? "系统核心勿关闭" : "Keep enabled",
                isFromLLM: false
            )
        }

        if label.contains("keystone") || label.contains("updater") || label.contains("update") {
            return AIBatchAnnotation(
                itemID: item.id, category: .closable,
                summary: isZH ? "应用后台静默自动更新检测服务" : "Background silent auto-updater helper",
                advice: isZH ? "不想后台常驻可关" : "Optional to disable",
                isFromLLM: false
            )
        }

        if path == "/bin/zsh" || path == "/bin/bash" || path == "/bin/sh" || label.contains("http") || label.contains("server") || label.contains("docker") || label.contains("brew") || label.contains("redis") || label.contains("mysql") || label.contains("autostart") {
            return AIBatchAnnotation(
                itemID: item.id, category: .devTool,
                summary: isZH ? "自定义脚本或本地开发服务开机自启项" : "Custom script or local development service auto-start",
                advice: isZH ? "按开发需要开关" : "Toggle as needed",
                isFromLLM: false
            )
        }

        if item.codeSign == .validThirdParty || item.codeSign == .apple {
            return AIBatchAnnotation(
                itemID: item.id, category: .commonApp,
                summary: isZH ? "已签名的常用软件后台辅助服务（\(item.displayName)）" : "Signed background helper for \(item.displayName)",
                advice: isZH ? "常用软件可按需保留" : "Keep if you use app",
                isFromLLM: false
            )
        }

        return AIBatchAnnotation(
            itemID: item.id, category: .closable,
            summary: isZH ? "未签名第三方自启动项（\(item.displayName)）" : "Unsigned third-party startup item (\(item.displayName))",
            advice: isZH ? "确认不需要可关闭" : "Disable if unneeded",
            isFromLLM: false
        )
    }
}
