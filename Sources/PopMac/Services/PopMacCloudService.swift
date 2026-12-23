import Foundation
import Security

extension Notification.Name {
    static let popMacCloudCreditsUpdated = Notification.Name("popmac.cloud.credits.updated")
    static let popMacIncomingURL = Notification.Name("popmac.incoming.url")
}

struct DesktopAuthStartInfo: Sendable {
    let state: String
    let authURL: URL
}

enum DesktopAuthPollStatus: Sendable {
    case pending
    case approved(token: String, account: PopMacCloudAccount)
    case expired
    case consumed
}

struct PopMacCloudAccount: Sendable, Equatable {
    let email: String
    var isLifetimeMember: Bool
    var trialRemaining: Int
    var creditBalance: Int
    let creditsPerChat: Int
    let creditsPerBatch: Int
    let aiModel: String
}

// MARK: - macOS Keychain Storage for PopMac Cloud Session Token

enum PopMacCloudKeychain {
    private static let service = "com.popmac.cloud.session"
    private static let account = "default"

    static func saveToken(_ token: String) {
        guard let data = token.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)

        var attrs = query
        attrs[kSecValueData as String] = data
        attrs[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(attrs as CFDictionary, nil)
    }

    static func loadToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let token = String(data: data, encoding: .utf8),
              !token.isEmpty else {
            return nil
        }
        return token
    }

    static func clearToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - PopMac Cloud Membership & Redeem Code Client

actor PopMacCloudService {
    static let baseOrigin = "https://popmac.app"
    static let pricingURL = URL(string: "https://popmac.app/#pricing")!

    func startDesktopAuth() async -> Result<DesktopAuthStartInfo, Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/auth/desktop/start") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        do {
            let (data, http) = try await postJSON(url: url, body: [:], bearerToken: nil)
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            guard let state = json["state"] as? String, !state.isEmpty,
                  let authURLStr = json["authUrl"] as? String,
                  let authURL = URL(string: authURLStr) else {
                return .failure(makeError(500, "Invalid desktop auth start response"))
            }
            return .success(DesktopAuthStartInfo(state: state, authURL: authURL))
        } catch {
            return .failure(error)
        }
    }

    func pollDesktopAuth(state: String) async -> Result<DesktopAuthPollStatus, Error> {
        guard var comps = URLComponents(string: "\(Self.baseOrigin)/api/auth/desktop/poll") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        comps.queryItems = [URLQueryItem(name: "state", value: state)]
        guard let url = comps.url else {
            return .failure(makeError(400, "Invalid poll URL"))
        }

        var req = URLRequest(url: url)
        req.timeoutInterval = 10
        req.cachePolicy = .reloadIgnoringLocalCacheData
        req.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                return .failure(makeError(-1, "No HTTP response"))
            }
            if http.statusCode == 404 || http.statusCode == 410 {
                return .success(.expired)
            }
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            let status = (json["status"] as? String) ?? "pending"
            switch status {
            case "pending":
                return .success(.pending)
            case "consumed":
                return .success(.consumed)
            case "expired":
                return .success(.expired)
            case "approved":
                guard let token = json["token"] as? String, !token.isEmpty,
                      let userObj = json["user"] as? [String: Any],
                      let email = userObj["email"] as? String else {
                    return .failure(makeError(500, "Incomplete approved payload"))
                }
                let isMember = (userObj["isLifetimeMember"] as? Bool) ?? false
                let balance = (userObj["creditBalance"] as? Int) ?? 0
                let trialRem = (userObj["trialRemaining"] as? Int) ?? (isMember ? 0 : balance)
                let account = PopMacCloudAccount(
                    email: email,
                    isLifetimeMember: isMember,
                    trialRemaining: trialRem,
                    creditBalance: balance,
                    creditsPerChat: (json["creditsPerChat"] as? Int) ?? 1,
                    creditsPerBatch: (json["creditsPerBatch"] as? Int) ?? 1,
                    aiModel: (json["aiModel"] as? String) ?? "popmac-cloud"
                )
                return .success(.approved(token: token, account: account))
            default:
                return .success(.pending)
            }
        } catch {
            return .failure(error)
        }
    }

    func sendOTPCode(email: String) async -> Result<String, Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/auth/send-code") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        do {
            let (data, http) = try await postJSON(url: url, body: ["email": email], bearerToken: nil)
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            let msg = (json["message"] as? String) ?? "Verification code sent"
            return .success(msg)
        } catch {
            return .failure(error)
        }
    }

    func verifyOTPCode(
        email: String,
        code: String
    ) async -> Result<(token: String, account: PopMacCloudAccount, bonusGranted: Int), Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/auth/verify-code") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        do {
            let (data, http) = try await postJSON(url: url, body: ["email": email, "code": code], bearerToken: nil)
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            guard let token = json["token"] as? String, !token.isEmpty,
                  let userObj = json["user"] as? [String: Any],
                  let userEmail = userObj["email"] as? String else {
                return .failure(makeError(500, "Invalid login response"))
            }
            let isMember = (userObj["isLifetimeMember"] as? Bool) ?? false
            let balance = (userObj["creditBalance"] as? Int) ?? 0
            let trialRem = (userObj["trialRemaining"] as? Int) ?? (isMember ? 0 : balance)
            let bonus = (json["bonusGranted"] as? Int) ?? 0
            let account = PopMacCloudAccount(
                email: userEmail,
                isLifetimeMember: isMember,
                trialRemaining: trialRem,
                creditBalance: balance,
                creditsPerChat: 1,
                creditsPerBatch: 1,
                aiModel: "popmac-cloud"
            )
            return .success((token, account, bonus))
        } catch {
            return .failure(error)
        }
    }

    func fetchAccount(token: String) async -> Result<PopMacCloudAccount, Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/auth/me") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 12
        req.cachePolicy = .reloadIgnoringLocalCacheData
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                return .failure(makeError(-1, "No HTTP response"))
            }
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            guard (json["authenticated"] as? Bool) == true,
                  let userObj = json["user"] as? [String: Any],
                  let userEmail = userObj["email"] as? String else {
                return .failure(makeError(401, "Session expired, please sign in again"))
            }
            let isMember = (userObj["isLifetimeMember"] as? Bool) ?? false
            let balance = (userObj["creditBalance"] as? Int) ?? 0
            let trialRem = (userObj["trialRemaining"] as? Int) ?? (isMember ? 0 : balance)
            let account = PopMacCloudAccount(
                email: userEmail,
                isLifetimeMember: isMember,
                trialRemaining: trialRem,
                creditBalance: balance,
                creditsPerChat: (json["creditsPerChat"] as? Int) ?? 1,
                creditsPerBatch: (json["creditsPerBatch"] as? Int) ?? 1,
                aiModel: (json["aiModel"] as? String) ?? "popmac-cloud"
            )
            return .success(account)
        } catch {
            return .failure(error)
        }
    }

    func redeemCode(
        _ code: String,
        token: String
    ) async -> Result<(creditsGranted: Int, balanceAfter: Int, message: String), Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/redeem") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        do {
            let (data, http) = try await postJSON(url: url, body: ["code": code], bearerToken: token)
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            let granted = (json["creditsGranted"] as? Int) ?? 0
            let balance = (json["balanceAfter"] as? Int) ?? 0
            let message = (json["message"] as? String) ?? L10n.t("cloud.redeemOkFallback")
            return .success((granted, balance, message))
        } catch {
            return .failure(error)
        }
    }

    private func postJSON(
        url: URL,
        body: [String: Any],
        bearerToken: String?
    ) async throws -> (Data, HTTPURLResponse) {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 15
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")
        if let token = bearerToken, !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else {
            throw makeError(-1, "No HTTP response")
        }
        return (data, http)
    }

    private func parseJSON(_ data: Data) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    private func makeError(_ code: Int, _ message: String) -> NSError {
        NSError(domain: "PopMac.Cloud", code: code, userInfo: [NSLocalizedDescriptionKey: message])
    }
}
