import Darwin
import Foundation

struct LargeFileProgress: Sendable {
    let scannedCount: Int
    let foundCount: Int
    let foundBytes: Int64
}

actor LargeFileScannerService {
    nonisolated func scan(
        folder: URL,
        minSizeBytes: Int64,
        exclusions: [String],
        progress: @escaping @Sendable (LargeFileProgress) async -> Void
    ) async -> [LargeFileItem] {
        let worker = Task.detached(priority: .utility) {
            await Self.performScan(folder: folder, minSizeBytes: minSizeBytes, exclusions: exclusions, progress: progress)
        }
        return await withTaskCancellationHandler {
            await worker.value
        } onCancel: {
            worker.cancel()
        }
    }

    private nonisolated static func performScan(
        folder: URL,
        minSizeBytes: Int64,
        exclusions: [String],
        progress: @escaping @Sendable (LargeFileProgress) async -> Void
    ) async -> [LargeFileItem] {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .isPackageKey,
            .fileSizeKey,
            .totalFileAllocatedSizeKey,
            .contentModificationDateKey,
            .isUbiquitousItemKey
        ]

        guard let enumerator = fm.enumerator(
            at: folder,
            includingPropertiesForKeys: keys,
            options: [.skipsPackageDescendants]
        ) else {
            return []
        }

        let skippedDirs: Set<String> = [
            ".Trash", ".git", "node_modules", ".build", "DerivedData",
            "Library", "Applications", ".Spotlight-V100", ".fseventsd"
        ]
        let normalizedExclusions = exclusions.map { URL(fileURLWithPath: $0).standardizedFileURL.path }

        var results: [LargeFileItem] = []
        var scanned = 0
        var foundBytes: Int64 = 0

        while let fileURL = enumerator.nextObject() as? URL {
            if Task.isCancelled { return [] }

            let name = fileURL.lastPathComponent
            // When scanning $HOME root, skip Library & hidden VCS/Trash dirs for speed & safety
            if skippedDirs.contains(name) && fileURL.deletingLastPathComponent().standardizedFileURL == folder.standardizedFileURL {
                enumerator.skipDescendants()
                continue
            }
            if name == ".git" || name == "node_modules" || name == ".Trash" {
                enumerator.skipDescendants()
                continue
            }

            let path = fileURL.standardizedFileURL.path
            if normalizedExclusions.contains(where: { !$0.isEmpty && (path == $0 || path.hasPrefix($0 + "/")) }) {
                enumerator.skipDescendants()
                continue
            }

            guard let vals = try? fileURL.resourceValues(forKeys: Set(keys)),
                  vals.isSymbolicLink != true,
                  vals.isPackage != true,
                  vals.isRegularFile == true else {
                continue
            }

            // Skip iCloud / FileProvider dataless cloud-only placeholders (SF_DATALESS = 0x40000000)
            var st = stat()
            if lstat(path, &st) == 0 && (st.st_flags & 0x4000_0000) != 0 {
                continue
            }
            if vals.isUbiquitousItem == true,
               let status = try? fileURL.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]).ubiquitousItemDownloadingStatus,
               status == .notDownloaded {
                continue
            }

            scanned += 1
            let size = Int64(vals.totalFileAllocatedSize ?? vals.fileSize ?? 0)
            if size >= minSizeBytes {
                let ext = fileURL.pathExtension.lowercased()
                let category = LargeFileCategory.classify(extension: ext)
                results.append(LargeFileItem(
                    id: path,
                    url: fileURL,
                    name: name,
                    folderPath: fileURL.deletingLastPathComponent().path,
                    size: size,
                    modifiedAt: vals.contentModificationDate,
                    category: category,
                    isSelected: false
                ))
                foundBytes += size
            }

            if scanned % 300 == 0 {
                await progress(LargeFileProgress(
                    scannedCount: scanned,
                    foundCount: results.count,
                    foundBytes: foundBytes
                ))
                await Task.yield()
            }
        }

        await progress(LargeFileProgress(
            scannedCount: scanned,
            foundCount: results.count,
            foundBytes: foundBytes
        ))

        results.sort { $0.size > $1.size }
        return results
    }

    func trashSelected(items: [LargeFileItem], exclusions: [String]) async -> (trashed: Int, failed: Int, freedBytes: Int64, details: [(path: String, size: Int64, ok: Bool, err: String?)]) {
        var trashed = 0
        var failed = 0
        var freed: Int64 = 0
        var details: [(path: String, size: Int64, ok: Bool, err: String?)] = []

        for item in items where item.isSelected {
            do {
                try PathSafetyGuard.safeTrash(path: item.url.path, exclusions: exclusions)
                trashed += 1
                freed += item.size
                details.append((item.url.path, item.size, true, nil))
            } catch {
                failed += 1
                details.append((item.url.path, 0, false, error.localizedDescription))
            }
        }
        return (trashed, failed, freed, details)
    }
}
