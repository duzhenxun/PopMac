import AppKit
import CoreGraphics
import Darwin
import Foundation
import ImageIO
import Vision

// MARK: - Similar Photo Models

enum SimilarPhotoSensitivity: String, Codable, CaseIterable, Identifiable, Sendable {
    case strict
    case balanced
    case loose

    var id: String { rawValue }

    /// Maximum allowed aspect-ratio relative difference (prevents matching portrait with landscape or heavy crops).
    var maxAspectDiff: Double {
        switch self {
        case .strict: return 0.04
        case .balanced: return 0.08
        case .loose: return 0.12
        }
    }

    /// Stage 1 coarse gate: horizontal/vertical 64-bit dHash Hamming distance.
    var maxDHashDistance: Int {
        switch self {
        case .strict: return 4
        case .balanced: return 8
        case .loose: return 11
        }
    }

    /// Stage 1 coarse gate: 64-bit luminance aHash Hamming distance.
    var maxAHashDistance: Int {
        switch self {
        case .strict: return 4
        case .balanced: return 8
        case .loose: return 11
        }
    }

    /// Stage 1 coarse gate: RMS distance across 4x4 spatial RGB grid (0.0 identical .. 1.0 opposite).
    var maxSpatialColorDistance: Double {
        switch self {
        case .strict: return 0.08
        case .balanced: return 0.13
        case .loose: return 0.18
        }
    }

    /// Stage 2 fine structural correlation gate on 32x32 grayscale pixels (0..1).
    var minFineCorrelation: Double {
        switch self {
        case .strict: return 0.94
        case .balanced: return 0.88
        case .loose: return 0.80
        }
    }

    /// Stage 2 face-crop Vision feature distance gate (strictly separates different people in identical studio attire).
    var maxFaceCropDistance: Float {
        switch self {
        case .strict: return 0.24
        case .balanced: return 0.34
        case .loose: return 0.44
        }
    }

    /// Minimum final similarity score required to show a group (Default Recommended = 90%+).
    var minCombinedScore: Double {
        switch self {
        case .strict: return 0.95
        case .balanced: return 0.90
        case .loose: return 0.85
        }
    }

    var localizedLabel: String {
        L10n.t("sim.sensitivity.\(rawValue)")
    }
}

struct SimilarPhotoItem: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let url: URL
    let name: String
    let folderPath: String
    let size: Int64
    let pixelWidth: Int
    let pixelHeight: Int
    let modifiedAt: Date?
    let similarityPercent: Int
    var isBestKeeper: Bool
    var isSelectedForRemoval: Bool

    var resolutionLabel: String {
        guard pixelWidth > 0, pixelHeight > 0 else { return "" }
        return "\(pixelWidth)×\(pixelHeight)"
    }

    var pixelCount: Int64 {
        Int64(pixelWidth) * Int64(pixelHeight)
    }
}

struct SimilarPhotoGroup: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var photos: [SimilarPhotoItem]
    let averageSimilarityPercent: Int

    var reclaimableBytes: Int64 {
        photos
            .filter { $0.isSelectedForRemoval && !$0.isBestKeeper }
            .reduce(0) { $0 + $1.size }
    }

    var selectedRemovalCount: Int {
        photos.filter { $0.isSelectedForRemoval && !$0.isBestKeeper }.count
    }
}

struct SimilarPhotoProgress: Sendable {
    let phase: String
    let scannedFiles: Int
    let analyzedPhotos: Int
    let totalPhotos: Int
    let groupsFound: Int
}

struct SimilarPhotoScanResult: Sendable {
    let groups: [SimilarPhotoGroup]
    let scannedPhotoCount: Int
    let truncatedAtLimit: Bool
}

// MARK: - Async Thumbnail Cache (Low Memory)

final class SimilarPhotoThumbnailCache: @unchecked Sendable {
    static let shared = SimilarPhotoThumbnailCache()
    private let cache: NSCache<NSString, NSImage> = {
        let c = NSCache<NSString, NSImage>()
        c.countLimit = 180
        c.totalCostLimit = 32 * 1024 * 1024
        return c
    }()

    func cachedImage(for path: String) -> NSImage? {
        cache.object(forKey: path as NSString)
    }

    func loadThumbnail(url: URL, maxPixelSize: Int = 320) async -> NSImage? {
        let key = url.path as NSString
        if let existing = cache.object(forKey: key) {
            return existing
        }
        let cgImg = await Task.detached(priority: .utility) { () -> CGImage? in
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
            ]
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }.value

        guard let cgImg else { return nil }
        let img = NSImage(cgImage: cgImg, size: NSSize(width: cgImg.width, height: cgImg.height))
        cache.setObject(img, forKey: key, cost: maxPixelSize * maxPixelSize * 4)
        return img
    }
}

// MARK: - Similar Photo Service (2-Stage Structural Hash + 32x32 NCC + Face-Crop Verification)

actor SimilarPhotoService {
    private static let datalessFlag: UInt32 = 0x4000_0000
    private static let maxPhotosPerScan = 2000
    private static let minFileBytes: Int64 = 8 * 1024
    private static let minImageDimension = 64
    /// Only auto-preselect photos for removal when they are near-identical copies (>= 95% match).
    static let autoSelectMinSimilarityPercent = 95

    static let supportedExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "webp", "tiff", "tif", "bmp", "gif", "avif"
    ]

    struct PerceptualSignature: Sendable {
        let horizontalDHash: UInt64
        let verticalDHash: UInt64
        let averageHash: UInt64
        /// 4x4 grid of normalized RGB means (48 values in 0...1) capturing local composition.
        let spatialGridRGB: [Float]
        /// 32x32 normalized zero-mean unit-variance grayscale vector (1024 values) for high-res detail correlation.
        let fineGrayNorm: [Float]
        let aspectRatio: Double
    }

    private struct FaceProfile {
        let faceCount: Int
        /// Normalized bounding box (Vision coordinates 0..1) of the largest primary face.
        let primaryBox: CGRect?
        /// Vision feature print computed strictly on the cropped primary face + hair region.
        let primaryFaceFeature: VNFeaturePrintObservation?
    }

    nonisolated func scan(
        folder: URL,
        sensitivity: SimilarPhotoSensitivity,
        exclusions: [String],
        progress: @escaping @Sendable (SimilarPhotoProgress) async -> Void
    ) async -> SimilarPhotoScanResult {
        let worker = Task.detached(priority: .utility) {
            await Self.performScan(folder: folder, sensitivity: sensitivity, exclusions: exclusions, progress: progress)
        }
        return await withTaskCancellationHandler {
            await worker.value
        } onCancel: {
            worker.cancel()
        }
    }

    private struct PhotoCandidate {
        let url: URL
        let name: String
        let folderPath: String
        let size: Int64
        let modifiedAt: Date?
    }

    private struct AnalyzedPhoto {
        let candidate: PhotoCandidate
        let pixelWidth: Int
        let pixelHeight: Int
        let signature: PerceptualSignature
    }

    private nonisolated static func performScan(
        folder: URL,
        sensitivity: SimilarPhotoSensitivity,
        exclusions: [String],
        progress: @escaping @Sendable (SimilarPhotoProgress) async -> Void
    ) async -> SimilarPhotoScanResult {
        let fm = FileManager.default
        let normalizedExclusions = exclusions
            .map { URL(fileURLWithPath: $0).standardizedFileURL.path }
            .filter { !$0.isEmpty }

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
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return SimilarPhotoScanResult(groups: [], scannedPhotoCount: 0, truncatedAtLimit: false)
        }

        let skippedDirs: Set<String> = [".Trash", ".git", "node_modules", ".build", "DerivedData", "Library"]
        var candidates: [PhotoCandidate] = []
        var scannedFiles = 0
        var truncated = false

        // Phase 1: Discover local image files (skip cloud placeholders & tiny icons)
        while let fileURL = enumerator.nextObject() as? URL {
            if Task.isCancelled { return SimilarPhotoScanResult(groups: [], scannedPhotoCount: 0, truncatedAtLimit: false) }

            let name = fileURL.lastPathComponent
            if skippedDirs.contains(name) {
                enumerator.skipDescendants()
                continue
            }

            let path = fileURL.standardizedFileURL.path
            if normalizedExclusions.contains(where: { path == $0 || path.hasPrefix($0 + "/") }) {
                enumerator.skipDescendants()
                continue
            }

            scannedFiles += 1
            let ext = fileURL.pathExtension.lowercased()
            guard supportedExtensions.contains(ext) else {
                if scannedFiles % 400 == 0 {
                    await progress(SimilarPhotoProgress(
                        phase: L10n.t("sim.phaseDiscover"),
                        scannedFiles: scannedFiles,
                        analyzedPhotos: 0,
                        totalPhotos: candidates.count,
                        groupsFound: 0
                    ))
                    await Task.yield()
                }
                continue
            }

            guard let vals = try? fileURL.resourceValues(forKeys: Set(keys)),
                  vals.isSymbolicLink != true,
                  vals.isPackage != true,
                  vals.isRegularFile == true else {
                continue
            }

            var st = stat()
            if lstat(path, &st) == 0 && (st.st_flags & datalessFlag) != 0 {
                continue
            }
            if vals.isUbiquitousItem == true,
               let status = try? fileURL.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]).ubiquitousItemDownloadingStatus,
               status == .notDownloaded {
                continue
            }

            let size = Int64(vals.totalFileAllocatedSize ?? vals.fileSize ?? 0)
            guard size >= minFileBytes else { continue }

            candidates.append(PhotoCandidate(
                url: fileURL.standardizedFileURL,
                name: name,
                folderPath: fileURL.deletingLastPathComponent().path,
                size: size,
                modifiedAt: vals.contentModificationDate
            ))

            if candidates.count >= maxPhotosPerScan {
                truncated = true
                break
            }

            if scannedFiles % 250 == 0 {
                await progress(SimilarPhotoProgress(
                    phase: L10n.t("sim.phaseDiscover"),
                    scannedFiles: scannedFiles,
                    analyzedPhotos: 0,
                    totalPhotos: candidates.count,
                    groupsFound: 0
                ))
                await Task.yield()
            }
        }

        guard candidates.count >= 2 else {
            await progress(SimilarPhotoProgress(
                phase: L10n.t("sim.phaseDone"),
                scannedFiles: scannedFiles,
                analyzedPhotos: candidates.count,
                totalPhotos: candidates.count,
                groupsFound: 0
            ))
            return SimilarPhotoScanResult(groups: [], scannedPhotoCount: candidates.count, truncatedAtLimit: truncated)
        }

        // Phase 2: Compute perceptual structure hashes (H/V dHash + aHash) + 4x4 RGB grid + 32x32 fine luminance
        candidates.sort { a, b in
            if a.size != b.size { return a.size > b.size }
            return a.url.path.localizedStandardCompare(b.url.path) == .orderedAscending
        }

        var analyzed: [AnalyzedPhoto] = []
        analyzed.reserveCapacity(candidates.count)
        let total = candidates.count
        var lastEmit = Date.distantPast

        for (index, cand) in candidates.enumerated() {
            if Task.isCancelled { return SimilarPhotoScanResult(groups: [], scannedPhotoCount: analyzed.count, truncatedAtLimit: truncated) }

            autoreleasepool {
                if let extracted = Self.extractPerceptualSignature(url: cand.url) {
                    if extracted.width >= minImageDimension && extracted.height >= minImageDimension {
                        analyzed.append(AnalyzedPhoto(
                            candidate: cand,
                            pixelWidth: extracted.width,
                            pixelHeight: extracted.height,
                            signature: extracted.signature
                        ))
                    }
                }
            }

            let now = Date()
            if now.timeIntervalSince(lastEmit) >= 0.08 || index + 1 == total {
                lastEmit = now
                await progress(SimilarPhotoProgress(
                    phase: L10n.t("sim.phaseAnalyze"),
                    scannedFiles: scannedFiles,
                    analyzedPhotos: index + 1,
                    totalPhotos: total,
                    groupsFound: 0
                ))
                await Task.yield()
            }
        }

        guard analyzed.count >= 2 else {
            return SimilarPhotoScanResult(groups: [], scannedPhotoCount: analyzed.count, truncatedAtLimit: truncated)
        }

        // Phase 3: Seed-centered non-chaining clustering + Lazy Face-Crop Vision verification on matched portrait pairs
        await progress(SimilarPhotoProgress(
            phase: L10n.t("sim.phaseCluster"),
            scannedFiles: scannedFiles,
            analyzedPhotos: analyzed.count,
            totalPhotos: total,
            groupsFound: 0
        ))

        // Order seeds by highest pixel count -> largest file size -> earliest modified date
        analyzed.sort { a, b in
            let pxA = Int64(a.pixelWidth) * Int64(a.pixelHeight)
            let pxB = Int64(b.pixelWidth) * Int64(b.pixelHeight)
            if pxA != pxB { return pxA > pxB }
            if a.candidate.size != b.candidate.size { return a.candidate.size > b.candidate.size }
            let dA = a.candidate.modifiedAt ?? .distantFuture
            let dB = b.candidate.modifiedAt ?? .distantFuture
            if dA != dB { return dA < dB }
            return a.candidate.url.path < b.candidate.url.path
        }

        // Lazy cache for face profiles — only computed for photos that pass Stage 1 + 32x32 fine structural match!
        var faceCache: [Int: FaceProfile] = [:]
        func faceProfile(for idx: Int) -> FaceProfile {
            if let cached = faceCache[idx] { return cached }
            let extracted = autoreleasepool {
                Self.extractFaceProfile(url: analyzed[idx].candidate.url)
            }
            faceCache[idx] = extracted
            return extracted
        }

        var assigned = [Bool](repeating: false, count: analyzed.count)
        var groups: [SimilarPhotoGroup] = []

        for seedIdx in 0..<analyzed.count {
            if Task.isCancelled { return SimilarPhotoScanResult(groups: [], scannedPhotoCount: analyzed.count, truncatedAtLimit: truncated) }
            if assigned[seedIdx] { continue }

            let seed = analyzed[seedIdx]
            var matched: [(index: Int, score: Double)] = []

            for candIdx in (seedIdx + 1)..<analyzed.count where !assigned[candIdx] {
                guard let structuralScore = Self.similarityScore(
                    seed.signature,
                    analyzed[candIdx].signature,
                    sensitivity: sensitivity
                ) else {
                    continue
                }

                // Stage 2B: Portrait Face Verification ("人物要看脸呀")
                // Only runs on the tiny subset of pairs that already passed structural + 32x32 fine correlation.
                let seedFace = faceProfile(for: seedIdx)
                let candFace = faceProfile(for: candIdx)
                guard let finalScore = Self.verifyFaceCompatibility(
                    structuralScore: structuralScore,
                    lhs: seedFace,
                    rhs: candFace,
                    sensitivity: sensitivity
                ) else {
                    continue
                }

                if finalScore >= sensitivity.minCombinedScore {
                    matched.append((candIdx, finalScore))
                }
            }

            guard !matched.isEmpty else { continue }

            matched.sort { $0.score > $1.score }
            var accepted: [(index: Int, score: Double)] = []
            for item in matched {
                let candidateSig = analyzed[item.index].signature
                let coherentWithGroup = accepted.allSatisfy { prev in
                    Self.similarityScore(
                        analyzed[prev.index].signature,
                        candidateSig,
                        sensitivity: .loose
                    ) != nil
                }
                if coherentWithGroup {
                    accepted.append(item)
                }
            }

            guard !accepted.isEmpty else { continue }

            assigned[seedIdx] = true
            for item in accepted {
                assigned[item.index] = true
            }

            var items: [SimilarPhotoItem] = []
            items.append(SimilarPhotoItem(
                id: seed.candidate.url.path,
                url: seed.candidate.url,
                name: seed.candidate.name,
                folderPath: seed.candidate.folderPath,
                size: seed.candidate.size,
                pixelWidth: seed.pixelWidth,
                pixelHeight: seed.pixelHeight,
                modifiedAt: seed.candidate.modifiedAt,
                similarityPercent: 100,
                isBestKeeper: true,
                isSelectedForRemoval: false
            ))

            var scoreSum = 0
            for item in accepted {
                let entry = analyzed[item.index]
                let minPct = Int((sensitivity.minCombinedScore * 100).rounded())
                let pct = max(minPct, min(100, Int((item.score * 100).rounded())))
                scoreSum += pct
                items.append(SimilarPhotoItem(
                    id: entry.candidate.url.path,
                    url: entry.candidate.url,
                    name: entry.candidate.name,
                    folderPath: entry.candidate.folderPath,
                    size: entry.candidate.size,
                    pixelWidth: entry.pixelWidth,
                    pixelHeight: entry.pixelHeight,
                    modifiedAt: entry.candidate.modifiedAt,
                    similarityPercent: pct,
                    isBestKeeper: false,
                    isSelectedForRemoval: pct >= autoSelectMinSimilarityPercent
                ))
            }

            let minPct = Int((sensitivity.minCombinedScore * 100).rounded())
            let avgSim = max(minPct, min(100, scoreSum / accepted.count))
            groups.append(SimilarPhotoGroup(
                id: items[0].id,
                photos: items,
                averageSimilarityPercent: avgSim
            ))

            if seedIdx % 60 == 0 {
                await Task.yield()
            }
        }

        groups.sort { a, b in
            if a.averageSimilarityPercent != b.averageSimilarityPercent {
                return a.averageSimilarityPercent > b.averageSimilarityPercent
            }
            let totalA = a.photos.reduce(Int64(0)) { $0 + $1.size }
            let totalB = b.photos.reduce(Int64(0)) { $0 + $1.size }
            return totalA > totalB
        }

        await progress(SimilarPhotoProgress(
            phase: L10n.t("sim.phaseDone"),
            scannedFiles: scannedFiles,
            analyzedPhotos: analyzed.count,
            totalPhotos: total,
            groupsFound: groups.count
        ))

        return SimilarPhotoScanResult(groups: groups, scannedPhotoCount: analyzed.count, truncatedAtLimit: truncated)
    }

    // MARK: - Stage 1 + 2A: Perceptual Structure & 32x32 Fine Detail Scoring

    nonisolated static func similarityScore(
        _ lhs: PerceptualSignature,
        _ rhs: PerceptualSignature,
        sensitivity: SimilarPhotoSensitivity
    ) -> Double? {
        // 1. Aspect ratio gate
        let maxAspect = max(lhs.aspectRatio, rhs.aspectRatio)
        guard maxAspect > 0 else { return nil }
        let aspectDiff = abs(lhs.aspectRatio - rhs.aspectRatio) / maxAspect
        guard aspectDiff <= sensitivity.maxAspectDiff else { return nil }

        // 2. Dual-axis gradient dHash gate
        let hDist = (lhs.horizontalDHash ^ rhs.horizontalDHash).nonzeroBitCount
        let vDist = (lhs.verticalDHash ^ rhs.verticalDHash).nonzeroBitCount
        let avgDDist = Double(hDist + vDist) / 2.0
        guard max(hDist, vDist) <= sensitivity.maxDHashDistance + 2,
              avgDDist <= Double(sensitivity.maxDHashDistance) else {
            return nil
        }

        // 3. Luminance distribution aHash gate
        let aDist = (lhs.averageHash ^ rhs.averageHash).nonzeroBitCount
        guard aDist <= sensitivity.maxAHashDistance else { return nil }

        // 4. 4x4 Spatial RGB grid RMS distance
        guard lhs.spatialGridRGB.count == 48, rhs.spatialGridRGB.count == 48 else { return nil }
        var sqSum: Double = 0
        var maxCellDist: Double = 0
        for cell in 0..<16 {
            let base = cell * 3
            let dr = Double(lhs.spatialGridRGB[base] - rhs.spatialGridRGB[base])
            let dg = Double(lhs.spatialGridRGB[base + 1] - rhs.spatialGridRGB[base + 1])
            let db = Double(lhs.spatialGridRGB[base + 2] - rhs.spatialGridRGB[base + 2])
            let cellSq = (dr * dr + dg * dg + db * db) / 3.0
            sqSum += cellSq
            let cellDist = sqrt(cellSq)
            if cellDist > maxCellDist { maxCellDist = cellDist }
        }
        let rmsColorDist = sqrt(sqSum / 16.0)
        guard rmsColorDist <= sensitivity.maxSpatialColorDistance,
              maxCellDist <= sensitivity.maxSpatialColorDistance * 2.1 else {
            return nil
        }

        // 5. Stage 2A: 32x32 fine grayscale normalized cross-correlation (captures fine edges, hair, facial contour)
        guard lhs.fineGrayNorm.count == 1024, rhs.fineGrayNorm.count == 1024 else { return nil }
        var dot: Double = 0
        for i in 0..<1024 {
            dot += Double(lhs.fineGrayNorm[i] * rhs.fineGrayNorm[i])
        }
        let fineCorr = max(0.0, min(1.0, dot))
        guard fineCorr >= sensitivity.minFineCorrelation else { return nil }

        let dScore = 1.0 - (avgDDist / 64.0)
        let aScore = 1.0 - (Double(aDist) / 64.0)
        let colorScore = max(0.0, 1.0 - (rmsColorDist / 0.55))
        let combined = 0.40 * fineCorr + 0.25 * dScore + 0.15 * aScore + 0.20 * colorScore

        return combined >= sensitivity.minCombinedScore ? min(1.0, max(0.0, combined)) : nil
    }

    // MARK: - Stage 2B: Portrait Face-Crop Vision Verification

    private nonisolated static func verifyFaceCompatibility(
        structuralScore: Double,
        lhs: FaceProfile,
        rhs: FaceProfile,
        sensitivity: SimilarPhotoSensitivity
    ) -> Double? {
        // If neither photo has a detected face, keep structural score as-is (landscapes, screenshots, documents, etc.)
        if lhs.faceCount == 0 && rhs.faceCount == 0 {
            return structuralScore
        }
        // One photo has a clear face and the other doesn't -> not the same portrait
        if (lhs.faceCount == 0) != (rhs.faceCount == 0) {
            return nil
        }
        // Different number of people in the frame -> not duplicates
        if abs(lhs.faceCount - rhs.faceCount) > 0 {
            return nil
        }
        // Verify primary face position/size roughly aligns (same shot, not a zoomed crop or different person standing elsewhere)
        if let b1 = lhs.primaryBox, let b2 = rhs.primaryBox {
            let centerShift = hypot(b1.midX - b2.midX, b1.midY - b2.midY)
            if centerShift > 0.16 {
                return nil
            }
        }
        // Compare Vision feature print strictly on the cropped face + hair region
        guard let fp1 = lhs.primaryFaceFeature, let fp2 = rhs.primaryFaceFeature else {
            return structuralScore
        }
        var faceDist: Float = 1.0
        guard (try? fp1.computeDistance(&faceDist, to: fp2)) != nil else {
            return structuralScore
        }
        guard faceDist <= sensitivity.maxFaceCropDistance else {
            return nil
        }
        let faceSim = max(0.0, min(1.0, 1.0 - Double(faceDist) / 1.05))
        // Blend structural similarity with face similarity (face weighs 50% on portraits!)
        return 0.50 * structuralScore + 0.50 * faceSim
    }

    private nonisolated static func extractFaceProfile(url: URL) -> FaceProfile {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return FaceProfile(faceCount: 0, primaryBox: nil, primaryFaceFeature: nil)
        }
        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 512
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) else {
            return FaceProfile(faceCount: 0, primaryBox: nil, primaryFaceFeature: nil)
        }

        let faceReq = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([faceReq])
        } catch {
            return FaceProfile(faceCount: 0, primaryBox: nil, primaryFaceFeature: nil)
        }

        let faces = (faceReq.results ?? []).filter { $0.boundingBox.width >= 0.08 && $0.boundingBox.height >= 0.08 }
        guard let primary = faces.max(by: { ($0.boundingBox.width * $0.boundingBox.height) < ($1.boundingBox.width * $1.boundingBox.height) }) else {
            return FaceProfile(faceCount: 0, primaryBox: nil, primaryFaceFeature: nil)
        }

        // Convert Vision normalized box (bottom-left origin) to CGImage pixel rect (top-left origin),
        // expanded slightly to include hairstyle, forehead, and jawline so hair/identity changes stand out sharply.
        let imgW = CGFloat(cgImage.width)
        let imgH = CGFloat(cgImage.height)
        let b = primary.boundingBox
        let padW = b.width * 0.25
        let padH = b.height * 0.28
        let normX = max(0, b.minX - padW)
        let normY = max(0, b.minY - padH * 0.65)
        let normMaxX = min(1, b.maxX + padW)
        let normMaxY = min(1, b.maxY + padH * 1.15)

        let cropRect = CGRect(
            x: normX * imgW,
            y: (1.0 - normMaxY) * imgH,
            width: max(16, (normMaxX - normX) * imgW),
            height: max(16, (normMaxY - normY) * imgH)
        ).integral

        guard let faceCrop = cgImage.cropping(to: cropRect) else {
            return FaceProfile(faceCount: faces.count, primaryBox: primary.boundingBox, primaryFaceFeature: nil)
        }

        let fpReq = VNGenerateImageFeaturePrintRequest()
        let cropHandler = VNImageRequestHandler(cgImage: faceCrop, options: [:])
        do {
            try cropHandler.perform([fpReq])
            let obs = fpReq.results?.first as? VNFeaturePrintObservation
            return FaceProfile(faceCount: faces.count, primaryBox: primary.boundingBox, primaryFaceFeature: obs)
        } catch {
            return FaceProfile(faceCount: faces.count, primaryBox: primary.boundingBox, primaryFaceFeature: nil)
        }
    }

    // MARK: - Feature Extraction

    private nonisolated static func extractPerceptualSignature(url: URL) -> (width: Int, height: Int, signature: PerceptualSignature)? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let rawW = (props?[kCGImagePropertyPixelWidth] as? Int) ?? 0
        let rawH = (props?[kCGImagePropertyPixelHeight] as? Int) ?? 0
        let orientation = (props?[kCGImagePropertyOrientation] as? Int) ?? 1
        let swapped = orientation >= 5 && orientation <= 8
        let origWidth = swapped ? rawH : rawW
        let origHeight = swapped ? rawW : rawH

        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 256
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary) else {
            return nil
        }

        let width = origWidth > 0 ? origWidth : cgImage.width
        let height = origHeight > 0 ? origHeight : cgImage.height
        guard width > 0, height > 0 else { return nil }

        guard let hGray = grayscalePixels(cgImage, width: 9, height: 8),
              let vGray = grayscalePixels(cgImage, width: 8, height: 9),
              let aGray = grayscalePixels(cgImage, width: 8, height: 8),
              let fineGray = grayscalePixels(cgImage, width: 32, height: 32),
              let rgb4x4 = colorPixels(cgImage, width: 4, height: 4) else {
            return nil
        }

        var hHash: UInt64 = 0
        var bit = 0
        for row in 0..<8 {
            for col in 0..<8 {
                if hGray[row * 9 + col] > hGray[row * 9 + col + 1] {
                    hHash |= (UInt64(1) << UInt64(bit))
                }
                bit += 1
            }
        }

        var vHash: UInt64 = 0
        bit = 0
        for row in 0..<8 {
            for col in 0..<8 {
                if vGray[row * 8 + col] > vGray[(row + 1) * 8 + col] {
                    vHash |= (UInt64(1) << UInt64(bit))
                }
                bit += 1
            }
        }

        let avgLum = aGray.reduce(0) { $0 + Int($1) } / 64
        var aHash: UInt64 = 0
        for i in 0..<64 where Int(aGray[i]) >= avgLum {
            aHash |= (UInt64(1) << UInt64(i))
        }

        var grid = [Float]()
        grid.reserveCapacity(48)
        for i in 0..<16 {
            let base = i * 4
            grid.append(Float(rgb4x4[base]) / 255.0)
            grid.append(Float(rgb4x4[base + 1]) / 255.0)
            grid.append(Float(rgb4x4[base + 2]) / 255.0)
        }

        // Normalize 32x32 grayscale vector to zero-mean, unit L2 norm for fast cosine / NCC correlation
        var mean: Float = 0
        for v in fineGray { mean += Float(v) }
        mean /= 1024.0
        var centered = [Float](repeating: 0, count: 1024)
        var normSq: Float = 0
        for i in 0..<1024 {
            let c = Float(fineGray[i]) - mean
            centered[i] = c
            normSq += c * c
        }
        let invNorm: Float = normSq > 1e-4 ? (1.0 / sqrt(normSq)) : 0
        for i in 0..<1024 {
            centered[i] *= invNorm
        }

        let sig = PerceptualSignature(
            horizontalDHash: hHash,
            verticalDHash: vHash,
            averageHash: aHash,
            spatialGridRGB: grid,
            fineGrayNorm: centered,
            aspectRatio: Double(width) / Double(height)
        )
        return (width, height, sig)
    }

    private nonisolated static func grayscalePixels(_ image: CGImage, width: Int, height: Int) -> [UInt8]? {
        var pixels = [UInt8](repeating: 0, count: width * height)
        guard let ctx = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return pixels
    }

    private nonisolated static func colorPixels(_ image: CGImage, width: Int, height: Int) -> [UInt8]? {
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let ctx = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return pixels
    }

    func trashSelected(groups: [SimilarPhotoGroup], exclusions: [String]) async -> (trashed: Int, failed: Int, freedBytes: Int64, details: [(path: String, size: Int64, ok: Bool, err: String?)]) {
        var trashed = 0
        var failed = 0
        var freed: Int64 = 0
        var details: [(path: String, size: Int64, ok: Bool, err: String?)] = []

        for group in groups {
            let keepers = group.photos.filter(\.isBestKeeper)
            guard !keepers.isEmpty else { continue }
            for photo in group.photos where photo.isSelectedForRemoval && !photo.isBestKeeper {
                do {
                    try PathSafetyGuard.safeTrash(path: photo.url.path, exclusions: exclusions)
                    trashed += 1
                    freed += photo.size
                    details.append((photo.url.path, photo.size, true, nil))
                } catch {
                    failed += 1
                    details.append((photo.url.path, 0, false, error.localizedDescription))
                }
            }
        }
        return (trashed, failed, freed, details)
    }
}
