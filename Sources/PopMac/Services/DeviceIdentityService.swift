import CryptoKit
import Foundation
import IOKit
import Security

/// Generates a stable, privacy-preserving unique Mac device identifier using
/// hardware IOPlatformUUID hashed with SHA-256 (with Keychain fallback for VMs).
struct DeviceIdentity: Sendable {
    let deviceId: String
    let deviceName: String
    let deviceModel: String
    let osVersion: String

    static let current: DeviceIdentity = {
        let rawUUID = readIOPlatformUUID() ?? loadOrCreateFallbackUUID()
        let digest = SHA256.hash(data: Data("popmac-device-v1:\(rawUUID)".utf8))
        let deviceId = digest.map { String(format: "%02x", $0) }.joined()

        let rawName = (Host.current().localizedName ?? ProcessInfo.processInfo.hostName)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let deviceName = String(rawName.prefix(80))
        let deviceModel = readHardwareModel() ?? "Mac"

        let v = ProcessInfo.processInfo.operatingSystemVersion
        let osVersion = "macOS \(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"

        return DeviceIdentity(
            deviceId: deviceId,
            deviceName: deviceName,
            deviceModel: deviceModel,
            osVersion: osVersion
        )
    }()

    static func applyHeaders(to request: inout URLRequest) {
        let info = Self.current
        request.setValue(info.deviceId, forHTTPHeaderField: "X-PopMac-Device-Id")
        if let encodedName = percentEncodeHeader(info.deviceName) {
            request.setValue(encodedName, forHTTPHeaderField: "X-PopMac-Device-Name")
        }
        if let encodedModel = percentEncodeHeader(info.deviceModel) {
            request.setValue(encodedModel, forHTTPHeaderField: "X-PopMac-Device-Model")
        }
        if let encodedOS = percentEncodeHeader(info.osVersion) {
            request.setValue(encodedOS, forHTTPHeaderField: "X-PopMac-OS-Version")
        }
    }

    private static func percentEncodeHeader(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trimmed
    }

    private static func readIOPlatformUUID() -> String? {
        let service = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching("IOPlatformExpertDevice")
        )
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        guard let prop = IORegistryEntryCreateCFProperty(
            service,
            kIOPlatformUUIDKey as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? String else {
            return nil
        }
        let cleaned = prop.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : cleaned
    }

    private static func readHardwareModel() -> String? {
        var size: size_t = 0
        guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 1 else {
            return nil
        }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &buffer, &size, nil, 0) == 0 else {
            return nil
        }
        let model = String(cString: buffer).trimmingCharacters(in: .whitespacesAndNewlines)
        return model.isEmpty ? nil : model
    }

    private static func loadOrCreateFallbackUUID() -> String {
        let service = "com.popmac.device.identity"
        let account = "fallback_uuid"

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
           let data = result as? Data,
           let existing = String(data: data, encoding: .utf8),
           !existing.isEmpty {
            return existing
        }

        let created = UUID().uuidString
        if let data = created.data(using: .utf8) {
            let deleteQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account
            ]
            SecItemDelete(deleteQuery as CFDictionary)

            var attrs = deleteQuery
            attrs[kSecValueData as String] = data
            attrs[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(attrs as CFDictionary, nil)
        }
        return created
    }
}
