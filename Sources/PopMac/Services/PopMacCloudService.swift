import CryptoKit
import Darwin
import Foundation

extension Notification.Name {
    static let popMacCloudCreditsUpdated = Notification.Name("popmac.cloud.credits.updated")
    static let popMacCloudDeviceWarning = Notification.Name("popmac.cloud.device.warning")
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
    var deviceCount: Int = 0
    var deviceLimit: Int = 5
    var deviceWarning: Bool = false
    var deviceWarningMessage: String? = nil
    var hasBoundReferrer: Bool = false
    var canBindReferrer: Bool = false
}

enum PopMacPayoutMethod: String, CaseIterable, Identifiable, Sendable {
    case alipay
    case paypal

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .alipay: return L10n.t("share.payout.alipay")
        case .paypal: return L10n.t("share.payout.paypal")
        }
    }
}

struct PopMacReferralPayout: Identifiable, Sendable, Equatable {
    let id: String
    let amountCents: Int
    let method: String
    let account: String
    let accountName: String
    let status: String // pending | paid | rejected
    let createdAt: Date
}

struct PopMacReferralInvitee: Identifiable, Sendable, Equatable {
    let id: String
    let maskedEmail: String
    let joinedAt: Date
    let isPaid: Bool
    let commissionCents: Int
}

struct PopMacReferralSummary: Sendable, Equatable {
    var referralCode: String
    var shareUrl: String
    var commissionPercent: Int
    var minPayoutCents: Int
    var totalEarnedCents: Int
    var pendingPayoutCents: Int
    var paidOutCents: Int
    var availableCents: Int
    var canWithdraw: Bool
    var isLifetimeMember: Bool
    var hasBoundReferrer: Bool
    var canBindReferrer: Bool
    var invitedCount: Int
    var paidInvitedCount: Int
    var payouts: [PopMacReferralPayout]
    var invitees: [PopMacReferralInvitee]
}

// MARK: - Hardware-Bound AES-256-GCM Encrypted Local Session Storage (Zero Keychain Prompts)

enum PopMacCloudKeychain {
    static var defaultSessionURL: URL {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support", isDirectory: true)
        return appSupport
            .appendingPathComponent("PopMac", isDirectory: true)
            .appendingPathComponent(".session.dat", isDirectory: false)
    }

    private static var encryptionKey: SymmetricKey {
        let digest = SHA256.hash(data: Data("popmac-session-aes256-v1:\(DeviceIdentity.hardwareSeed)".utf8))
        return SymmetricKey(data: digest)
    }

    static func saveToken(_ token: String, fileURL: URL = defaultSessionURL) {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let plaintext = trimmed.data(using: .utf8) else { return }

        do {
            let sealed = try AES.GCM.seal(plaintext, using: encryptionKey)
            guard let combined = sealed.combined else { return }

            let dir = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            _ = chmod(dir.path, 0o700)

            try combined.write(to: fileURL, options: .atomic)
            _ = chmod(fileURL.path, 0o600)
        } catch {
            // Silently ignore write failure; user can sign in again
        }
    }

    static func loadToken(fileURL: URL = defaultSessionURL) -> String? {
        guard let combined = try? Data(contentsOf: fileURL), !combined.isEmpty else {
            return nil
        }
        do {
            let box = try AES.GCM.SealedBox(combined: combined)
            let plaintext = try AES.GCM.open(box, using: encryptionKey)
            guard let token = String(data: plaintext, encoding: .utf8), !token.isEmpty else {
                return nil
            }
            return token
        } catch {
            // Corrupted or copied from another Mac: cannot decrypt, treat as signed out silently
            return nil
        }
    }

    static func clearToken(fileURL: URL = defaultSessionURL) {
        try? FileManager.default.removeItem(at: fileURL)
    }
}

// MARK: - PopMac Cloud Membership & Redeem Code Client

actor PopMacCloudService {
    static let baseOrigin = "https://popmac.app"
    static let pricingURL = URL(string: "https://popmac.app/#pricing")!
    static let memberCenterURL = URL(string: "https://popmac.app/member/")!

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
        DeviceIdentity.applyHeaders(to: &req)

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
                    aiModel: (json["aiModel"] as? String) ?? "popmac-cloud",
                    deviceCount: (userObj["deviceCount"] as? Int) ?? 0,
                    deviceLimit: (userObj["deviceLimit"] as? Int) ?? 5,
                    deviceWarning: (userObj["deviceWarning"] as? Bool) ?? false,
                    deviceWarningMessage: userObj["deviceWarningMessage"] as? String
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
                aiModel: "popmac-cloud",
                deviceCount: (userObj["deviceCount"] as? Int) ?? 0,
                deviceLimit: (userObj["deviceLimit"] as? Int) ?? 5,
                deviceWarning: (userObj["deviceWarning"] as? Bool) ?? false,
                deviceWarningMessage: userObj["deviceWarningMessage"] as? String,
                hasBoundReferrer: (userObj["hasBoundReferrer"] as? Bool) ?? false,
                canBindReferrer: (userObj["canBindReferrer"] as? Bool) ?? (!isMember)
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
        DeviceIdentity.applyHeaders(to: &req)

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
                aiModel: (json["aiModel"] as? String) ?? "popmac-cloud",
                deviceCount: (userObj["deviceCount"] as? Int) ?? 0,
                deviceLimit: (userObj["deviceLimit"] as? Int) ?? 5,
                deviceWarning: (userObj["deviceWarning"] as? Bool) ?? false,
                deviceWarningMessage: userObj["deviceWarningMessage"] as? String,
                hasBoundReferrer: (userObj["hasBoundReferrer"] as? Bool) ?? false,
                canBindReferrer: (userObj["canBindReferrer"] as? Bool) ?? (!isMember)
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

    func fetchReferralSummary(token: String) async -> Result<PopMacReferralSummary, Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/referral/summary") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 12
        req.cachePolicy = .reloadIgnoringLocalCacheData
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("PopMac/\(L10n.appVersion)", forHTTPHeaderField: "User-Agent")
        DeviceIdentity.applyHeaders(to: &req)

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                return .failure(makeError(-1, "No HTTP response"))
            }
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            let code = (json["referralCode"] as? String) ?? ""
            let shareUrl = (json["shareUrl"] as? String) ?? "\(Self.baseOrigin)/?ref=\(code)"
            let pct = (json["commissionPercent"] as? Int) ?? 50
            let minPayoutCents = (json["minPayoutCents"] as? Int) ?? 1000
            let isMember = (json["isLifetimeMember"] as? Bool) ?? false
            let hasBound = (json["hasBoundReferrer"] as? Bool) ?? false
            let canBind = (json["canBindReferrer"] as? Bool) ?? false
            let stats = (json["stats"] as? [String: Any]) ?? [:]
            let invitedCount = (stats["invitedCount"] as? Int) ?? 0
            let paidCount = (stats["paidInvitedCount"] as? Int) ?? 0
            let bal = (json["balance"] as? [String: Any]) ?? [:]
            let totalEarned = (bal["totalEarnedCents"] as? Int) ?? 0
            let pendingPayout = (bal["pendingPayoutCents"] as? Int) ?? 0
            let paidOut = (bal["paidOutCents"] as? Int) ?? 0
            let available = (bal["availableCents"] as? Int) ?? 0
            let canWithdraw = (bal["canWithdraw"] as? Bool) ?? (available >= minPayoutCents)

            let rawPayouts = (json["payouts"] as? [[String: Any]]) ?? []
            let payouts: [PopMacReferralPayout] = rawPayouts.compactMap { row in
                guard let id = row["id"] as? String else { return nil }
                let ms = (row["createdAt"] as? Double) ?? Double((row["createdAt"] as? Int) ?? 0)
                return PopMacReferralPayout(
                    id: id,
                    amountCents: (row["amountCents"] as? Int) ?? 0,
                    method: (row["method"] as? String) ?? "alipay",
                    account: (row["account"] as? String) ?? "",
                    accountName: (row["accountName"] as? String) ?? "",
                    status: (row["status"] as? String) ?? "pending",
                    createdAt: Date(timeIntervalSince1970: ms / 1000.0)
                )
            }

            let rawInvitees = (json["invitees"] as? [[String: Any]]) ?? []
            let invitees: [PopMacReferralInvitee] = rawInvitees.compactMap { row in
                guard let id = row["id"] as? String else { return nil }
                let masked = (row["maskedEmail"] as? String) ?? "user***"
                let ms = (row["joinedAt"] as? Double) ?? Double((row["joinedAt"] as? Int) ?? 0)
                let paid = (row["isPaid"] as? Bool) ?? false
                let comm = (row["commissionCents"] as? Int) ?? 0
                return PopMacReferralInvitee(
                    id: id,
                    maskedEmail: masked,
                    joinedAt: Date(timeIntervalSince1970: ms / 1000.0),
                    isPaid: paid,
                    commissionCents: comm
                )
            }
            return .success(PopMacReferralSummary(
                referralCode: code,
                shareUrl: shareUrl,
                commissionPercent: pct,
                minPayoutCents: minPayoutCents,
                totalEarnedCents: totalEarned,
                pendingPayoutCents: pendingPayout,
                paidOutCents: paidOut,
                availableCents: available,
                canWithdraw: canWithdraw,
                isLifetimeMember: isMember,
                hasBoundReferrer: hasBound,
                canBindReferrer: canBind,
                invitedCount: invitedCount,
                paidInvitedCount: paidCount,
                payouts: payouts,
                invitees: invitees
            ))
        } catch {
            return .failure(error)
        }
    }

    func updateReferralCode(
        _ code: String,
        token: String
    ) async -> Result<(referralCode: String, shareUrl: String), Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/referral/code") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        do {
            let (data, http) = try await postJSON(url: url, body: ["code": code], bearerToken: token)
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            let newCode = (json["referralCode"] as? String) ?? code
            let shareUrl = (json["shareUrl"] as? String) ?? "\(Self.baseOrigin)/?ref=\(newCode)"
            return .success((newCode, shareUrl))
        } catch {
            return .failure(error)
        }
    }

    func requestReferralWithdrawal(
        method: PopMacPayoutMethod,
        account: String,
        accountName: String,
        token: String
    ) async -> Result<Int, Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/referral/withdraw") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        do {
            let (data, http) = try await postJSON(
                url: url,
                body: [
                    "method": method.rawValue,
                    "account": account,
                    "accountName": accountName,
                ],
                bearerToken: token
            )
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            let payoutObj = (json["payout"] as? [String: Any]) ?? [:]
            return .success((payoutObj["amountCents"] as? Int) ?? 0)
        } catch {
            return .failure(error)
        }
    }

    func bindReferralCode(_ code: String, token: String) async -> Result<Int, Error> {
        guard let url = URL(string: "\(Self.baseOrigin)/api/referral/bind") else {
            return .failure(makeError(400, "Invalid API URL"))
        }
        do {
            let (data, http) = try await postJSON(url: url, body: ["code": code], bearerToken: token)
            let json = parseJSON(data)
            guard (200...299).contains(http.statusCode) else {
                return .failure(makeError(http.statusCode, (json["error"] as? String) ?? "HTTP \(http.statusCode)"))
            }
            let trialRemaining = (json["trialRemaining"] as? Int) ?? 0
            return .success(trialRemaining)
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
        DeviceIdentity.applyHeaders(to: &req)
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
