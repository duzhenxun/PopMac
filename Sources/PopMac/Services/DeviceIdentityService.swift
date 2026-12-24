import CryptoKit
import Darwin
import Foundation
import IOKit

/// Generates a stable, privacy-preserving unique Mac device identifier using
/// hardware IOPlatformUUID hashed with SHA-256 (with owner-only local file fallback for VMs — zero Keychain prompts).
struct DeviceIdentity: Sendable {
    let deviceId: String
    let deviceName: String
    let deviceModel: String
    let osVersion: String

    /// Hardware-bound seed (IOPlatformUUID or persistent local fallback UUID) used for device ID and local session encryption.
    static let hardwareSeed: String = {
        readIOPlatformUUID() ?? loadOrCreateFallbackUUID()
    }()

    static let current: DeviceIdentity = {
        let digest = SHA256.hash(data: Data("popmac-device-v1:\(hardwareSeed)".utf8))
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
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support", isDirectory: true)
        let dir = appSupport.appendingPathComponent("PopMac", isDirectory: true)
        let fileURL = dir.appendingPathComponent(".device_id", isDirectory: false)

        if let raw = try? String(contentsOf: fileURL, encoding: .utf8) {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                return trimmed
            }
        }

        let defaultsKey = "com.popmac.device.fallback_uuid"
        if let existing = UserDefaults.standard.string(forKey: defaultsKey), !existing.isEmpty {
            return existing
        }

        let created = UUID().uuidString
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            _ = chmod(dir.path, 0o700)
            try Data(created.utf8).write(to: fileURL, options: .atomic)
            _ = chmod(fileURL.path, 0o600)
        } catch {
            UserDefaults.standard.set(created, forKey: defaultsKey)
        }
        return created
    }
}
