import CryptoKit
import Darwin
import Foundation

struct DuplicateProgressInfo: Sendable {
    let phase: String
    let scannedFiles: Int
    let candidateFiles: Int
    let hashedFiles: Int
}

actor DuplicateScannerService {
    private struct FileCandidate {
        let url: URL
        let size: Int64
        let modifiedAt: Date?
        let dev: UInt64
        let inode: UInt64
    }

    private struct PhysicalKey: Hashable {
        let dev: UInt64
        let inode: UInt64
    }

    /// Runs completely off the actor on a low-priority utility task so cancelling & switching folders
    /// never queues behind a previous scan, and never starves the Swift Concurrency cooperative pool.
    nonisolated func scan(
        folder: URL,
        minSizeBytes: Int64 = 1024,
        progress: @escaping @Sendable (DuplicateProgressInfo) async -> Void
    ) async -> [DuplicateGroupModel] {
        let worker = Task.detached(priority: .utility) {
            await Self.performScan(folder: folder, minSizeBytes: minSizeBytes, progress: progress)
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
        progress: @escaping @Sendable (DuplicateProgressInfo) async -> Void
    ) async -> [DuplicateGroupModel] {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [
            .isRegularFileKey,
            .isSymbolicLinkKey,
            .isPackageKey,
            .fileSizeKey,
            .contentModificationDateKey,
            .isUbiquitousItemKey
        ]

        guard let enumerator = fm.enumerator(
            at: folder,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return []
        }

        // Stage 1: Group by exact file size (skipping symlinks, packages, cloud-only, and hard-link duplicates)
        var sizeBuckets: [Int64: [FileCandidate]] = [:]
        var seenPhysical = Set<PhysicalKey>()
        var scannedCount = 0

        let skippedDirNames: Set<String> = [".git", "node_modules", ".build", "DerivedData", ".Trash"]

        while let fileURL = enumerator.nextObject() as? URL {
            if Task.isCancelled { return [] }
            let lastComp = fileURL.lastPathComponent
            if skippedDirNames.contains(lastComp) {
                enumerator.skipDescendants()
                continue
            }

            guard let vals = try? fileURL.resourceValues(forKeys: Set(keys)),
                  vals.isSymbolicLink != true,
                  vals.isPackage != true,
                  vals.isRegularFile == true else {
                continue
            }

            // Skip iCloud un-downloaded placeholders
            if vals.isUbiquitousItem == true,
               let status = try? fileURL.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]).ubiquitousItemDownloadingStatus,
               status == .notDownloaded {
                continue
            }

            let size = Int64(vals.fileSize ?? 0)
            guard size >= minSizeBytes else { continue }

            var st = stat()
            guard lstat(fileURL.path, &st) == 0 else { continue }
            // Skip macOS dataless cloud placeholders (SF_DATALESS = 0x40000000) so reading never blocks on iCloud/OneDrive downloads
            if (st.st_flags & 0x4000_0000) != 0 { continue }
            let phys = PhysicalKey(dev: UInt64(st.st_dev), inode: UInt64(st.st_ino))
            if seenPhysical.contains(phys) {
                // Hard link pointing to same physical data; do not treat as duplicate
                continue
            }
            seenPhysical.insert(phys)

            scannedCount += 1
            if scannedCount % 250 == 0 {
                await progress(DuplicateProgressInfo(
                    phase: L10n.t("dup.phaseSize"),
                    scannedFiles: scannedCount,
                    candidateFiles: 0,
                    hashedFiles: 0
                ))
                await Task.yield()
            }

            sizeBuckets[size, default: []].append(FileCandidate(
                url: fileURL,
                size: size,
                modifiedAt: vals.contentModificationDate,
                dev: phys.dev,
                inode: phys.inode
            ))
        }

        // Filter buckets with >= 2 candidates
        let candidateBuckets = sizeBuckets.values.filter { $0.count >= 2 }
        let totalCandidates = candidateBuckets.reduce(0) { $0 + $1.count }
        if totalCandidates == 0 { return [] }

        // Stage 2: Fast partial hash (first 4KB + last 4KB)
        var partialBuckets: [String: [FileCandidate]] = [:]
        var processed = 0
        for bucket in candidateBuckets {
            for cand in bucket {
                if Task.isCancelled { return [] }
                if let pHash = Self.fastPartialHash(url: cand.url, fileSize: cand.size) {
                    partialBuckets["\(cand.size):\(pHash)", default: []].append(cand)
                }
                processed += 1
                if processed % 50 == 0 {
                    await progress(DuplicateProgressInfo(
                        phase: L10n.t("dup.phasePartial"),
                        scannedFiles: scannedCount,
                        candidateFiles: totalCandidates,
                        hashedFiles: processed
                    ))
                    await Task.yield()
                }
            }
        }

        // Stage 3: Full SHA-256 verification on remaining collisions
        let finalCandidates = partialBuckets.values.filter { $0.count >= 2 }
        let finalTotal = finalCandidates.reduce(0) { $0 + $1.count }
        var fullBuckets: [String: [FileCandidate]] = [:]
        var fullHashed = 0

        for bucket in finalCandidates {
            for cand in bucket {
                if Task.isCancelled { return [] }
                if let digest = Self.fullSHA256(url: cand.url) {
                    fullBuckets["\(cand.size):\(digest)", default: []].append(cand)
                }
                fullHashed += 1
                if fullHashed % 15 == 0 || fullHashed == finalTotal {
                    await progress(DuplicateProgressInfo(
                        phase: L10n.t("dup.phaseFull"),
                        scannedFiles: scannedCount,
                        candidateFiles: finalTotal,
                        hashedFiles: fullHashed
                    ))
                    await Task.yield()
                }
            }
        }

        var groups: [DuplicateGroupModel] = []
        for (key, cands) in fullBuckets where cands.count >= 2 {
            // Sort so oldest / shortest path becomes default keeper
            let sorted = cands.sorted { a, b in
                let dA = a.modifiedAt ?? .distantFuture
                let dB = b.modifiedAt ?? .distantFuture
                if dA != dB { return dA < dB }
                return a.url.path.count < b.url.path.count
            }
            let digest = String(key.split(separator: ":").last ?? "")
            let entries = sorted.enumerated().map { idx, c in
                DuplicateFileEntry(
                    id: c.url.path,
                    url: c.url,
                    name: c.url.lastPathComponent,
                    folderPath: c.url.deletingLastPathComponent().path,
                    size: c.size,
                    modifiedAt: c.modifiedAt,
                    isKeeper: idx == 0,
                    isSelectedForRemoval: idx > 0
                )
            }
            groups.append(DuplicateGroupModel(
                id: key,
                digest: digest,
                fileSize: sorted[0].size,
                files: entries
            ))
        }

        groups.sort { $0.reclaimableBytes > $1.reclaimableBytes }
        return groups
    }

    func trashSelected(groups: [DuplicateGroupModel], exclusions: [String]) async -> (trashed: Int, failed: Int, freedBytes: Int64, paths: [String]) {
        var trashed = 0
        var failed = 0
        var freed: Int64 = 0
        var paths: [String] = []

        for group in groups {
            // Safety check: never trash every copy in a group
            let keepers = group.files.filter { $0.isKeeper || !$0.isSelectedForRemoval }
            guard !keepers.isEmpty else { continue }

            for file in group.files where file.isSelectedForRemoval && !file.isKeeper {
                do {
                    try PathSafetyGuard.safeTrash(path: file.url.path, exclusions: exclusions)
                    trashed += 1
                    freed += file.size
                    paths.append(file.url.path)
                } catch {
                    failed += 1
                }
            }
        }
        return (trashed, failed, freed, paths)
    }

    static func fastPartialHash(url: URL, fileSize: Int64) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        let sampleLen = 4096
        var hasher = SHA256()
        if let head = try? handle.read(upToCount: sampleLen) {
            hasher.update(data: head)
        }
        if fileSize > Int64(sampleLen) {
            let offset = UInt64(max(0, fileSize - Int64(sampleLen)))
            try? handle.seek(toOffset: offset)
            if let tail = try? handle.read(upToCount: sampleLen) {
                hasher.update(data: tail)
            }
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    nonisolated static func fullSHA256(url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        var cancelled = false
        while true {
            if Task.isCancelled {
                cancelled = true
                break
            }
            let finished: Bool = autoreleasepool {
                guard let chunk = try? handle.read(upToCount: 1_048_576), !chunk.isEmpty else {
                    return true
                }
                hasher.update(data: chunk)
                return false
            }
            if finished { break }
        }
        guard !cancelled else { return nil }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
