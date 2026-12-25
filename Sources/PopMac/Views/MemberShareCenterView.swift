import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Multi-Region Viral Share Engine
// Chinese UI: WeChat Moments / Xiaohongshu / Douyin / X
// Overseas UI (EN/DE/FR/JA/KO): X / Reddit / Threads / Short Link

enum SharePlatform: String, CaseIterable, Identifiable, Sendable {
    case wechat
    case xiaohongshu
    case douyin
    case x
    case reddit
    case threads
    case link

    var id: String { rawValue }

    /// Returns the 4 most relevant share channels for the current UI language.
    static func platforms(for language: AppLanguage) -> [SharePlatform] {
        switch language {
        case .zhHans, .zhHant:
            return [.wechat, .xiaohongshu, .douyin, .x]
        case .en, .de, .fr, .ja, .ko:
            return [.x, .reddit, .threads, .link]
        }
    }

    var localizedTitle: String {
        L10n.t("share.platform.\(rawValue)")
    }

    var systemImage: String {
        switch self {
        case .wechat: return "message.fill"
        case .xiaohongshu: return "book.closed.fill"
        case .douyin: return "music.note"
        case .x: return "paperplane.fill"
        case .reddit: return "bubble.left.and.bubble.right.fill"
        case .threads: return "at"
        case .link: return "link"
        }
    }

    var aspectBadge: String {
        switch self {
        case .wechat, .xiaohongshu, .threads: return "3:4"
        case .douyin: return "9:16"
        case .x, .reddit, .link: return "16:9"
        }
    }

    var isLandscapePoster: Bool {
        switch self {
        case .x, .reddit, .link: return true
        case .wechat, .xiaohongshu, .douyin, .threads: return false
        }
    }

    /// Xiaohongshu & Douyin penalize QR codes and external URLs; hide QR automatically on those platforms.
    var includesQRCode: Bool {
        switch self {
        case .xiaohongshu, .douyin: return false
        case .wechat, .x, .reddit, .threads, .link: return true
        }
    }

    var posterSize: CGSize {
        switch self {
        case .wechat, .xiaohongshu, .threads: return CGSize(width: 420, height: 560)
        case .douyin: return CGSize(width: 360, height: 640)
        case .x, .reddit, .link: return CGSize(width: 600, height: 338)
        }
    }

    var tipText: String {
        L10n.t("share.tip.\(rawValue)")
    }

    /// Generates platform- and language-native viral copy — strictly focusing on
    /// "free to use via link/code" without ever mentioning trial counts or credits.
    func buildCopy(
        freedText: String,
        code: String,
        shareURL: String,
        language: AppLanguage = L10n.shared.language
    ) -> String {
        switch self {
        case .wechat:
            return """
            刚用 PopMac 给我的 Mac 做完深度体检，一下释放了 \(freedText) 空间！
            最省心的是内置 AI，每项缓存和后台进程都能直接告诉你「能不能删」，完全本地运行不上传文件。

            通过这个链接免费使用：
            \(shareURL)
            （专属分享码：\(code)）
            """
        case .xiaohongshu:
            return """
            Mac 空间告急别乱删！刚用这个工具清出 \(freedText) 空间✨

            找了好久的原生轻量 Mac 清理软件 PopMac，界面超清爽：
            ✅ 一键智能扫系统、微信、钉钉、浏览器、Xcode 缓存
            ✅ 相似照片 90%+ 人脸校验，不误删不同动作回忆
            ✅ 双击看哪个软件在偷偷读写磁盘/跑流量
            ✅ 接了 AI 直接告诉你每一项「能不能删」，本地运行不上传文件

            想免费试试可以直接搜 popmac.app 或评论区扣 1，填我的分享码 \(code) 即可免费使用～

            #Mac清理 #Mac必备软件 #苹果电脑清理 #效率工具 #AI工具 #MacBook技巧
            """
        case .douyin:
            return """
            你的 Mac 磁盘又爆红了？别再瞎花几百块买清理软件了！
            刚用这个原生 AI 工具一扫，直接给电脑腾出 \(freedText) 空间，微信钉钉缓存、重复大文件、实时网速写盘监控全搞定，关键还能让 AI 告诉你到底能不能删！

            直接搜 popmac.app 输入分享码 \(code) 即可免费使用！
            #Mac技巧 #苹果电脑 #电脑清理 #数码好物 #MacBook #效率神器
            """
        case .x:
            switch language {
            case .ja:
                return """
                ネイティブ製 Mac クリーナー PopMac で一気に \(freedText) 解放しました⚡️

                ・完全ローカル動作＆オープンソース（ファイル送信なし）
                ・AI がキャッシュや起動項目を「消して安全か」即解説
                ・90%+ 顔認識対応の類似写真整理＆リアルタイム I/O 監視

                このリンクから無料で使えます👇
                \(shareURL)

                #Macアプリ #MacBook #macOS #便利アプリ
                """
            case .ko:
                return """
                네이티브 SwiftUI 맥 클리너 PopMac으로 방금 \(freedText) 정리했습니다⚡️

                • 100% 로컬 실행 · 오픈소스 (파일 업로드 없음)
                • 캐시·시작 항목마다 AI가 "지워도 안전한지" 바로 설명
                • 90%+ 얼굴 인식 유사 사진 정리 & 실시간 디스크/트래픽 모니터

                이 링크로 무료 사용해 보세요:
                \(shareURL)

                #맥북 #맥앱 #macOS #MacBook
                """
            case .de:
                return """
                Gerade \(freedText) auf meinem Mac in Sekunden freigegeben mit PopMac ⚡️

                • 100% lokal & nativ in SwiftUI (kein Datei-Upload, Open Source)
                • Integrierte KI erklärt, was sicher gelöscht werden darf
                • 90%+ ähnliche Fotos mit Gesichtserkennung & Live-Disk/Netz-Monitor

                Kostenlos nutzen über meinen Link:
                \(shareURL)

                #macOS #MacBook #MacApps #OpenSource
                """
            case .fr:
                return """
                Je viens de libérer \(freedText) sur mon Mac en quelques secondes avec PopMac ⚡️

                • 100% local, natif SwiftUI et open source (zéro envoi de fichiers)
                • L'IA intégrée explique si chaque cache peut être supprimé sans risque
                • Photos similaires (90%+) avec détection de visage & moniteur I/O en direct

                Essayez-le gratuitement via mon lien :
                \(shareURL)

                #macOS #MacBook #MacApps #OpenSource
                """
            case .en, .zhHans, .zhHant:
                return """
                Just freed \(freedText) on my Mac in seconds with PopMac ⚡️

                • 100% local native SwiftUI cleaner (open source, zero file uploads)
                • Built-in AI explains what's safe to delete
                • 90%+ face-aware similar photo finder + live per-app Disk/Network monitor

                Use it free via my link:
                \(shareURL)

                #macOS #MacCleaner #MacBook #IndieDev #AI
                """
            }
        case .reddit:
            switch language {
            case .ja:
                return """
                Mac の「システムデータ」整理で PopMac を試したら \(freedText) 解放できました。

                良かった点：
                - 純 SwiftUI の軽量ネイティブ動作・ソース公開でファイル送信なし
                - 怪しいキャッシュやポート横の AI ボタンで「削除して安全か」をすぐ確認できる
                - 類似写真（90%+ 顔判定）やアプリ別リアルタイム I/O 監視も内蔵

                基本機能は無料です。興味がある方はこちらからどうぞ：
                \(shareURL)（紹介コード：\(code)）
                """
            case .ko:
                return """
                맥북 저장 공간 정리하다가 네이티브 오픈소스 툴 PopMac 써봤는데 바로 \(freedText) 확보했습니다.

                써보니 좋았던 점:
                - 순수 SwiftUI 기반이라 가볍고 파일 업로드 없이 완전 로컬 동작
                - 캐시/시작 항목/포트 옆 AI 버튼으로 "지워도 안전한지" 바로 설명해 줌
                - 90%+ 얼굴 인식 유사 사진 정리 + 실시간 디스크/네트워크 점유 앱 확인

                핵심 정리 기능은 무료로 쓸 수 있습니다:
                \(shareURL) (공유 코드: \(code))
                """
            case .de:
                return """
                Habe gerade mit PopMac (nativer, quelloffener SwiftUI-Cleaner) \(freedText) auf meinem Mac freigegeben.

                Warum es mir gefällt:
                - 100% lokal, Open Source, kein Abo-Zwang
                - Eingebaute KI erklärt pro Cache/Port/Autostart-Eintrag, ob man es gefahrlos löschen kann
                - Live-Monitor zeigt genau, welche App gerade SSD oder Netzwerk nutzt

                Über diesen Link kostenlos nutzbar:
                \(shareURL) (Code: \(code))
                """
            case .fr:
                return """
                Je viens de récupérer \(freedText) sur mon Mac avec PopMac, un utilitaire natif SwiftUI open source.

                Ce que j'apprécie vraiment :
                - 100% local, aucun envoi de fichiers, sans abonnement
                - L'IA explique en un clic si un cache, port ou élément de démarrage peut être supprimé sans danger
                - Moniteur disque/réseau par application en temps réel + tri de photos similaires

                Lien gratuit pour tester :
                \(shareURL) (Code : \(code))
                """
            case .en, .zhHans, .zhHant:
                return """
                Just cleared \(freedText) off my Mac with PopMac — a lightweight, open-source native SwiftUI cleaner (no subscriptions).

                What stood out:
                - Scans system, browser, messaging & Xcode/Brew/Node caches locally (zero file uploads)
                - Built-in AI button next to every cache folder, launch item, or open port to explain "is this safe to delete?"
                - Face-aware 90%+ similar photo finder + double-click live per-app Disk & Network monitor

                Core tools are free to use here:
                \(shareURL) (Share code: \(code))
                """
            }
        case .threads:
            switch language {
            case .ja:
                return """
                Mac の容量パンパン問題、PopMac で一発 \(freedText) 空いた✨
                「これ消していい？」を AI が教えてくれて、しかも完全ローカル＆オープンソースだから安心感すごい。

                ここから無料で使えるよ👇
                \(shareURL)
                """
            case .ko:
                return """
                맥북 용량 부족해서 PopMac 돌려봤는데 한 번에 \(freedText) 정리됨✨
                캐시마다 AI가 지워도 되는지 바로 알려주고 100% 로컬 오픈소스라 안심하고 쓸 수 있어요.

                무료 사용 링크 👇
                \(shareURL)
                """
            case .de:
                return """
                Gerade \(freedText) Speicher auf dem Mac mit PopMac freigeräumt ✨
                Die eingebaute KI sagt dir bei jedem Cache, ob Löschen sicher ist — 100% lokal & Open Source.

                Kostenlos ausprobieren 👇
                \(shareURL)
                """
            case .fr:
                return """
                \(freedText) libérés sur mon Mac en un clic avec PopMac ✨
                L'IA te dit si chaque cache est sûr à supprimer — 100% local et open source.

                Essai gratuit ici 👇
                \(shareURL)
                """
            case .en, .zhHans, .zhHant:
                return """
                Freed \(freedText) on my Mac in one scan with PopMac ✨
                Best part: it has a built-in AI button that tells you if a weird cache or background process is actually safe to delete — 100% local & open source.

                Use it free here 👇
                \(shareURL)
                """
            }
        case .link:
            switch language {
            case .ja:
                return """
                ネイティブ Mac クリーナー「PopMac」で \(freedText) 解放しました（完全ローカル・オープンソース・AI 削除判定付き）。
                無料利用リンク：\(shareURL)（紹介コード：\(code)）
                """
            case .ko:
                return """
                네이티브 오픈소스 맥 클리너 PopMac으로 \(freedText) 정리했습니다 (100% 로컬 · AI 삭제 안전 설명 지원).
                무료 사용 링크: \(shareURL) (공유 코드: \(code))
                """
            case .de:
                return """
                PopMac (nativer Open-Source Mac Cleaner mit KI-Erklärung, 100% lokal) hat gerade \(freedText) auf meinem Mac freigegeben.
                Kostenlos nutzen: \(shareURL) (Code: \(code))
                """
            case .fr:
                return """
                PopMac (nettoyeur Mac natif open source avec explication IA, 100% local) vient de libérer \(freedText) sur mon Mac.
                Utiliser gratuitement : \(shareURL) (Code : \(code))
                """
            case .en, .zhHans, .zhHant:
                return """
                Freed \(freedText) on my Mac with PopMac — native open-source Mac cleaner with AI "safe to delete?" (100% local, zero uploads).
                Use it free: \(shareURL) (Code: \(code))
                """
            }
        }
    }
}

// MARK: - Native CoreImage QR Generator

enum PopMacQRGenerator {
    static func makeQRImage(from text: String, size: CGFloat = 240) -> NSImage? {
        guard let data = text.data(using: .utf8) else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scale = max(4.0, size / max(1, output.extent.width))
        let transformed = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext()
        guard let cgImage = context.createCGImage(transformed, from: transformed.extent) else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
    }
}

// MARK: - Native Member & Share Center Sheet

struct MemberShareCenterView: View {
    @ObservedObject var viewModel: AppViewModel
    @ObservedObject private var l10n = L10n.shared
    @Environment(\.dismiss) private var dismiss

    @State private var selectedPlatform: SharePlatform = SharePlatform.platforms(for: L10n.shared.language).first ?? .x
    @State private var customCodeInput: String = ""
    @State private var bindCodeInput: String = ""
    @State private var freedOverrideText: String = ""
    @State private var showWithdrawForm: Bool = false
    @State private var payoutMethod: PopMacPayoutMethod = (L10n.shared.language == .zhHans || L10n.shared.language == .zhHant) ? .alipay : .paypal
    @State private var payoutAccountInput: String = ""
    @State private var payoutNameInput: String = ""
    @State private var copiedLinkFeedback: Bool = false
    @State private var copiedCopyFeedback: Bool = false
    @State private var copiedPosterFeedback: Bool = false
    @State private var sheetToastText: String? = nil
    @State private var sheetToastIsError: Bool = false
    @State private var sheetToastTask: Task<Void, Never>? = nil

    private var effectiveCode: String {
        if let code = viewModel.referralSummary?.referralCode, !code.isEmpty {
            return code
        }
        // Deterministic local fallback code for preview before backend sync
        if let email = viewModel.cloudAccount?.email, !email.isEmpty {
            let alphabet = Array("23456789ABCDEFGHJKMNPQRSTUVWXYZ")
            var hash: UInt64 = 5381
            for byte in email.utf8 {
                hash = ((hash << 5) &+ hash) &+ UInt64(byte)
            }
            var chars: [Character] = []
            for _ in 0..<4 {
                chars.append(alphabet[Int(hash % UInt64(alphabet.count))])
                hash /= UInt64(alphabet.count)
            }
            return String(chars)
        }
        return "POP4"
    }

    private var effectiveShareURL: String {
        if let url = viewModel.referralSummary?.shareUrl, !url.isEmpty {
            return url
        }
        return "\(PopMacCloudService.baseOrigin)/?ref=\(effectiveCode)"
    }

    private var effectivePosterURL: String {
        effectiveShareURL
    }

    private var commissionPercent: Int {
        viewModel.referralSummary?.commissionPercent ?? 50
    }

    private var minPayoutCents: Int {
        viewModel.referralSummary?.minPayoutCents ?? 1000
    }

    private var availableCents: Int {
        viewModel.referralSummary?.availableCents ?? 0
    }

    private var totalEarnedCents: Int {
        viewModel.referralSummary?.totalEarnedCents ?? 0
    }

    private var canWithdraw: Bool {
        availableCents >= minPayoutCents
    }

    private func formatUSD(_ cents: Int) -> String {
        String(format: "$%.2f", Double(cents) / 100.0)
    }

    private var effectiveFreedText: String {
        let trimmed = freedOverrideText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let bytes = viewModel.lastFreedBytesForShare > 0
            ? viewModel.lastFreedBytesForShare
            : viewModel.logStore.totalBytesFreed
        if bytes > 0 {
            return ByteFormatter.string(bytes)
        }
        return "14.8 GB"
    }

    private var availablePlatforms: [SharePlatform] {
        SharePlatform.platforms(for: l10n.language)
    }

    private var generatedCopy: String {
        selectedPlatform.buildCopy(
            freedText: effectiveFreedText,
            code: effectiveCode,
            shareURL: effectivePosterURL,
            language: l10n.language
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top Bar
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(PulseTheme.primaryTint)
                        .frame(width: 36, height: 36)
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(PulseTheme.primary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("share.centerTitle"))
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundColor(PulseTheme.textPrimary)
                    Text(highlightedCommissionSubtitle)
                        .font(.system(size: 12))
                        .foregroundColor(PulseTheme.textSecondary)
                }

                Spacer()

                SecondaryOutlineButton(title: L10n.t("share.openWebCenter"), icon: "safari") {
                    viewModel.openMemberCenterWeb()
                }

                SecondaryOutlineButton(title: L10n.t("ai.configModel"), icon: "slider.horizontal.3") {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        viewModel.showAIConfigSheet = true
                    }
                }

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(PulseTheme.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(PulseTheme.canvasBg))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color.white)
            .overlay(Divider(), alignment: .bottom)

            ScrollView {
                HStack(alignment: .top, spacing: 18) {
                    // Left Column: Account & Payout Balance, Share Code, Platform Copy, Invitees
                    VStack(alignment: .leading, spacing: 14) {
                        accountAndCommissionBanner
                        if canWithdraw && showWithdrawForm {
                            withdrawalFormCard
                        }
                        shareCodeCard
                        platformCopyCard
                        if let payouts = viewModel.referralSummary?.payouts, !payouts.isEmpty {
                            payoutHistoryCard(payouts)
                        }
                        if viewModel.referralSummary?.canBindReferrer == true {
                            bindFriendCodeCard
                        }
                        inviteeListCard
                    }
                    .frame(maxWidth: .infinity)

                    // Right Column: Live Poster Preview & Copy/Save Actions
                    posterPreviewColumn
                        .frame(width: 340)
                }
                .padding(20)
            }
            .background(PulseTheme.canvasBg)
        }
        .frame(width: 920, height: 680)
        .preferredColorScheme(.light)
        .overlay(alignment: .bottom) {
            if let toast = sheetToastText {
                HStack(spacing: 8) {
                    Image(systemName: sheetToastIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(sheetToastIsError ? Color(red: 1.0, green: 0.55, blue: 0.52) : Color(red: 0.35, green: 0.94, blue: 0.65))
                    Text(verbatim: toast)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(Color(red: 0.10, green: 0.14, blue: 0.19).opacity(0.95))
                        .shadow(color: Color.black.opacity(0.22), radius: 12, y: 4)
                )
                .padding(.bottom, 18)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear {
            syncPlatformAndPayoutForLanguage(l10n.language)
            syncInputFields()
            Task {
                await viewModel.refreshReferralSummary()
                syncInputFields()
            }
        }
        .onChange(of: l10n.language) { newLang in
            syncPlatformAndPayoutForLanguage(newLang)
        }
        .onChange(of: viewModel.referralSummary) { _ in
            syncInputFields()
        }
        .onChange(of: viewModel.toastMessage) { newToast in
            if let msg = newToast, !msg.isEmpty {
                showSheetToast(msg, isError: viewModel.toastIsError)
            }
        }
    }

    private func syncPlatformAndPayoutForLanguage(_ lang: AppLanguage) {
        let list = SharePlatform.platforms(for: lang)
        if !list.contains(selectedPlatform), let first = list.first {
            selectedPlatform = first
        }
        payoutMethod = (lang == .zhHans || lang == .zhHant) ? .alipay : .paypal
    }

    private func syncInputFields() {
        if customCodeInput.isEmpty {
            customCodeInput = effectiveCode
        }
        if !canWithdraw {
            showWithdrawForm = false
        }
    }

    private var highlightedCommissionSubtitle: AttributedString {
        let full = L10n.fmt("share.centerSub", commissionPercent)
        var attributed = AttributedString(full)
        let pct = "\(commissionPercent)%"
        let candidatePhrases = [
            "升级返佣 \(pct)",
            "升級返佣 \(pct)",
            "earn \(pct) commission",
            "紹介報酬 \(pct)",
            "\(pct) Provision",
            "업그레이드 \(pct) 수익",
            "\(pct) de commission",
            pct
        ]
        for phrase in candidatePhrases {
            if let range = attributed.range(of: phrase) {
                attributed[range].foregroundColor = Color(red: 0.88, green: 0.14, blue: 0.18)
                attributed[range].font = .system(size: 13, weight: .heavy)
                break
            }
        }
        return attributed
    }

    // MARK: - Left Column Cards

    private var accountAndCommissionBanner: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    if let acc = viewModel.cloudAccount {
                        Image(systemName: acc.isLifetimeMember ? "crown.fill" : "person.crop.circle.fill")
                            .foregroundColor(acc.isLifetimeMember ? Color(red: 1.0, green: 0.90, blue: 0.45) : .white)
                        Text(verbatim: acc.email)
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        BadgePill(
                            text: acc.isLifetimeMember ? L10n.t("cloud.memberBadge") : L10n.t("share.registeredTag"),
                            fg: .white,
                            bg: Color.white.opacity(0.22)
                        )
                    } else {
                        Text(L10n.t("sidebar.signInTitle"))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                }

                // High-contrast red highlight badge on crisp white pill for the 50% commission offer
                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text(L10n.fmt("share.heroPromoPill", commissionPercent))
                            .font(.system(size: 12.5, weight: .heavy))
                            .lineLimit(1)
                    }
                    .foregroundColor(Color(red: 0.88, green: 0.12, blue: 0.16))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.white))
                    .shadow(color: Color.black.opacity(0.10), radius: 3, y: 1)

                    Text(L10n.fmt("share.heroMinWithdrawNote", formatUSD(minPayoutCents)))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.94))
                        .lineLimit(1)
                }

                Text(L10n.t("share.heroFreeLinkNote"))
                    .font(.system(size: 11.5))
                    .foregroundColor(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 5) {
                Text(L10n.t("share.payout.availableLabel"))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.84))
                Text(verbatim: formatUSD(availableCents))
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)

                if canWithdraw {
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            showWithdrawForm.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "banknote.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text(L10n.t("share.payout.withdrawBtn"))
                                .font(.system(size: 11.5, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(LinearGradient(colors: [Color(red: 0.96, green: 0.62, blue: 0.08), Color(red: 0.91, green: 0.36, blue: 0.12)], startPoint: .leading, endPoint: .trailing))
                        )
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(L10n.fmt("share.payout.thresholdHint", formatUSD(minPayoutCents)))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.90))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.18)))
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(LinearGradient(colors: [PulseTheme.sidebarTop, PulseTheme.primaryDark], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
    }

    /// Only revealed when available balance >= $10 and user clicks "申请提现"
    private var withdrawalFormCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(L10n.t("share.payout.formTitle"), systemImage: "dollarsign.circle.fill")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Spacer()
                BadgePill(text: L10n.fmt("share.payout.availBadge", formatUSD(availableCents)), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
            }

            // Method Picker: 支付宝（国内） / PayPal（海外）
            HStack(spacing: 8) {
                ForEach(PopMacPayoutMethod.allCases) { method in
                    let active = payoutMethod == method
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            payoutMethod = method
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: method == .alipay ? "qrcode.viewfinder" : "globe")
                                .font(.system(size: 11, weight: .semibold))
                            Text(method.localizedTitle)
                                .font(.system(size: 12, weight: active ? .bold : .medium))
                        }
                        .foregroundColor(active ? .white : PulseTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(active ? PulseTheme.primary : PulseTheme.canvasBg))
                        .overlay(Capsule().stroke(active ? Color.clear : PulseTheme.cardBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            HStack(spacing: 8) {
                TextField(
                    payoutMethod == .alipay ? L10n.t("share.payout.alipayAccountPh") : L10n.t("share.payout.paypalAccountPh"),
                    text: $payoutAccountInput
                )
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 12))

                if payoutMethod == .alipay {
                    TextField(L10n.t("share.payout.realNamePh"), text: $payoutNameInput)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12))
                        .frame(width: 150)
                }
            }

            HStack(spacing: 8) {
                PrimaryGreenButton(
                    title: L10n.t("share.payout.submitBtn"),
                    icon: "paperplane.fill",
                    disabled: viewModel.isSavingReferral
                ) {
                    Task {
                        let ok = await viewModel.submitReferralWithdrawal(
                            method: payoutMethod,
                            account: payoutAccountInput,
                            accountName: payoutNameInput
                        )
                        if ok {
                            payoutAccountInput = ""
                            payoutNameInput = ""
                            showWithdrawForm = false
                        }
                    }
                }
                SecondaryOutlineButton(title: L10n.t("common.cancel")) {
                    showWithdrawForm = false
                }
                Spacer()
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.primary, lineWidth: 1.5))
    }

    private var shareCodeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(L10n.t("share.codeCardTitle"), systemImage: "ticket.fill")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Spacer()
                BadgePill(text: L10n.t("share.customizableTag"), fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
            }

            HStack(spacing: 8) {
                Text(verbatim: effectiveCode)
                    .font(.system(size: 18, weight: .heavy, design: .monospaced))
                    .foregroundColor(PulseTheme.primaryDark)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 9).fill(PulseTheme.primaryTint))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(PulseTheme.primary.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [4, 3])))

                TextField(L10n.t("share.customCodePh"), text: $customCodeInput)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12.5, design: .monospaced))

                PrimaryGreenButton(
                    title: L10n.t("share.saveCodeBtn"),
                    icon: "checkmark",
                    disabled: viewModel.isSavingReferral || viewModel.cloudAccount == nil
                ) {
                    Task { await viewModel.saveCustomReferralCode(customCodeInput) }
                }
            }

            HStack(spacing: 8) {
                Text(verbatim: effectivePosterURL)
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundColor(PulseTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(PulseTheme.canvasBg))

                Button {
                    copyStringToPasteboard(effectivePosterURL, toast: L10n.t("share.linkCopiedToast"))
                    flashCopyFeedback(.link)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: copiedLinkFeedback ? "checkmark.circle.fill" : "doc.on.doc")
                            .font(.system(size: 12, weight: .semibold))
                        Text(copiedLinkFeedback ? L10n.t("share.copiedShort") : L10n.t("share.copyLinkBtn"))
                            .font(.system(size: 12.5, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundColor(copiedLinkFeedback ? PulseTheme.primaryDark : PulseTheme.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(copiedLinkFeedback ? PulseTheme.primaryTint : Color.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(copiedLinkFeedback ? PulseTheme.primary : PulseTheme.cardBorder, lineWidth: 1)
                    )
                    .scaleEffect(copiedLinkFeedback ? 1.03 : 1.0)
                }
                .buttonStyle(.plain)
                .animation(.spring(response: 0.22, dampingFraction: 0.7), value: copiedLinkFeedback)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private var platformCopyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(L10n.t("share.platformTitle"), systemImage: "megaphone.fill")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Spacer()
                Text(L10n.t("share.platformSub"))
                    .font(.system(size: 11))
                    .foregroundColor(PulseTheme.textMuted)
            }

            // Region-Adaptive 4 Platform Pill Selector
            HStack(spacing: 6) {
                ForEach(availablePlatforms) { p in
                    let active = selectedPlatform == p
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            selectedPlatform = p
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: p.systemImage)
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(p.localizedTitle)
                                .font(.system(size: 11.5, weight: active ? .bold : .medium))
                                .lineLimit(1)
                            Text(verbatim: p.aspectBadge)
                                .font(.system(size: 9.5, design: .monospaced))
                                .opacity(0.8)
                        }
                        .foregroundColor(active ? .white : PulseTheme.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(active ? PulseTheme.primary : PulseTheme.canvasBg))
                        .overlay(Capsule().stroke(active ? Color.clear : PulseTheme.cardBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            // Anti-shadowban / Platform Tip
            Text(selectedPlatform.tipText)
                .font(.system(size: 11.5))
                .foregroundColor(PulseTheme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(PulseTheme.blueTint.opacity(0.55)))

            // Generated Copy Box
            Text(verbatim: generatedCopy)
                .font(.system(size: 12))
                .foregroundColor(PulseTheme.textPrimary)
                .textSelection(.enabled)
                .padding(11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 10).fill(PulseTheme.canvasBg))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(PulseTheme.cardBorder, lineWidth: 1))

            HStack(spacing: 8) {
                Button {
                    copyStringToPasteboard(generatedCopy, toast: L10n.t("share.copyCopiedToast"))
                    flashCopyFeedback(.copy)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: copiedCopyFeedback ? "checkmark.circle.fill" : "doc.on.clipboard.fill")
                            .font(.system(size: 12.5, weight: .bold))
                        Text(copiedCopyFeedback ? L10n.t("share.copiedCopyBtn") : L10n.t("share.copyCopyBtn"))
                            .font(.system(size: 13, weight: .bold))
                            .lineLimit(1)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(
                                copiedCopyFeedback
                                    ? LinearGradient(colors: [Color(red: 0.05, green: 0.68, blue: 0.45), Color(red: 0.02, green: 0.56, blue: 0.37)], startPoint: .leading, endPoint: .trailing)
                                    : LinearGradient(colors: [Color(red: 0.24, green: 0.44, blue: 0.96), Color(red: 0.41, green: 0.31, blue: 0.92)], startPoint: .leading, endPoint: .trailing)
                            )
                            .shadow(
                                color: (copiedCopyFeedback ? PulseTheme.primary : Color(red: 0.30, green: 0.38, blue: 0.94)).opacity(0.32),
                                radius: 7,
                                y: 2
                            )
                    )
                    .scaleEffect(copiedCopyFeedback ? 1.04 : 1.0)
                }
                .buttonStyle(.plain)
                .animation(.spring(response: 0.24, dampingFraction: 0.65), value: copiedCopyFeedback)

                if selectedPlatform == .x {
                    Button {
                        let encoded = generatedCopy.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                        if let url = URL(string: "https://twitter.com/intent/tweet?text=\(encoded)") {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.up.right.square.fill")
                                .font(.system(size: 12))
                            Text(L10n.t("share.postToXBtn"))
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(red: 0.08, green: 0.11, blue: 0.15)))
                    }
                    .buttonStyle(.plain)
                } else if selectedPlatform == .threads {
                    Button {
                        let encoded = generatedCopy.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                        if let url = URL(string: "https://www.threads.net/intent/post?text=\(encoded)") {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.up.right.square.fill")
                                .font(.system(size: 12))
                            Text(L10n.t("share.postToThreadsBtn"))
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(red: 0.08, green: 0.11, blue: 0.15)))
                    }
                    .buttonStyle(.plain)
                } else if selectedPlatform == .reddit {
                    Button {
                        copyStringToPasteboard(generatedCopy, toast: L10n.t("share.copyCopiedToast"))
                        if let url = URL(string: "https://www.reddit.com/r/macapps/submit") {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.up.right.square.fill")
                                .font(.system(size: 12))
                            Text(L10n.t("share.openRedditBtn"))
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(red: 0.96, green: 0.27, blue: 0.0)))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private func payoutHistoryCard(_ payouts: [PopMacReferralPayout]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L10n.t("share.payout.historyTitle"), systemImage: "clock.arrow.circlepath")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(PulseTheme.textPrimary)

            VStack(spacing: 5) {
                ForEach(payouts.prefix(6)) { p in
                    HStack {
                        Text(p.method == "alipay" ? L10n.t("share.payout.alipay") : L10n.t("share.payout.paypal"))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(PulseTheme.textPrimary)
                        Text(verbatim: p.account)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundColor(PulseTheme.textSecondary)
                            .lineLimit(1)
                        Spacer()
                        Text(verbatim: formatUSD(p.amountCents))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(PulseTheme.primaryDark)
                        BadgePill(
                            text: p.status == "paid"
                                ? L10n.t("share.payout.statusPaid")
                                : (p.status == "rejected" ? L10n.t("share.payout.statusRejected") : L10n.t("share.payout.statusPending")),
                            fg: p.status == "paid" ? PulseTheme.primaryDark : (p.status == "rejected" ? PulseTheme.coral : PulseTheme.amber),
                            bg: p.status == "paid" ? PulseTheme.primaryTint : (p.status == "rejected" ? PulseTheme.coralTint : PulseTheme.amberTint)
                        )
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(PulseTheme.canvasBg.opacity(0.65)))
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private var bindFriendCodeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L10n.t("share.bindCardTitle"), systemImage: "gift.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(PulseTheme.textPrimary)
            HStack(spacing: 8) {
                TextField(L10n.t("share.bindCodePh"), text: $bindCodeInput)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, design: .monospaced))
                PrimaryGreenButton(
                    title: L10n.t("share.bindBtn"),
                    icon: "checkmark.seal",
                    disabled: bindCodeInput.trimmingCharacters(in: .whitespacesAndNewlines).count < 4 || viewModel.isSavingReferral
                ) {
                    Task { await viewModel.bindFriendReferralCode(bindCodeInput) }
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private var inviteeListCard: some View {
        let s = viewModel.referralSummary
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Label(L10n.t("share.statsTitle"), systemImage: "person.2.fill")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Spacer()
                BadgePill(
                    text: L10n.fmt("share.invitedStat", s?.invitedCount ?? 0),
                    fg: PulseTheme.blue,
                    bg: PulseTheme.blueTint
                )
                BadgePill(
                    text: L10n.fmt("share.paidStat", s?.paidInvitedCount ?? 0),
                    fg: PulseTheme.primaryDark,
                    bg: PulseTheme.primaryTint
                )
            }

            if let list = s?.invitees, !list.isEmpty {
                VStack(spacing: 5) {
                    ForEach(list.prefix(10)) { item in
                        HStack {
                            Text(verbatim: item.maskedEmail)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(PulseTheme.textPrimary)
                            Spacer()
                            if item.commissionCents > 0 {
                                Text(verbatim: "+\(formatUSD(item.commissionCents))")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundColor(PulseTheme.primaryDark)
                            }
                            BadgePill(
                                text: item.isPaid ? L10n.t("share.statusPaid") : L10n.t("share.statusJoined"),
                                fg: item.isPaid ? PulseTheme.primaryDark : PulseTheme.textSecondary,
                                bg: item.isPaid ? PulseTheme.primaryTint : PulseTheme.canvasBg
                            )
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(PulseTheme.canvasBg.opacity(0.65)))
                    }
                }
            } else {
                Text(L10n.t("share.emptyInvitees"))
                    .font(.system(size: 12))
                    .foregroundColor(PulseTheme.textMuted)
                    .padding(.vertical, 6)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    // MARK: - Right Column: Live Poster Renderer

    private var posterPreviewColumn: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L10n.t("share.posterTitle"), systemImage: "photo.artframe")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)
                Spacer()
                BadgePill(text: selectedPlatform.aspectBadge, fg: PulseTheme.primaryDark, bg: PulseTheme.primaryTint)
            }

            HStack(spacing: 6) {
                Text(L10n.t("share.freedLabel"))
                    .font(.system(size: 11.5))
                    .foregroundColor(PulseTheme.textSecondary)
                TextField(effectiveFreedText, text: $freedOverrideText)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, weight: .semibold))
            }

            // Scaled Live Poster Preview
            let renderView = ShareAchievementPosterView(
                platform: selectedPlatform,
                freedText: effectiveFreedText,
                referralCode: effectiveCode,
                qrURL: effectivePosterURL
            )

            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(PulseTheme.canvasBg)
                renderView
                    .scaleEffect(previewScale(for: selectedPlatform))
                    .frame(
                        width: selectedPlatform.posterSize.width * previewScale(for: selectedPlatform),
                        height: selectedPlatform.posterSize.height * previewScale(for: selectedPlatform)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: Color.black.opacity(0.12), radius: 10, y: 4)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 410)

            HStack(spacing: 8) {
                Button {
                    copyPosterImage()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: copiedPosterFeedback ? "checkmark.circle.fill" : "photo.on.rectangle")
                            .font(.system(size: 12.5, weight: .bold))
                        Text(copiedPosterFeedback ? L10n.t("share.copiedPosterBtn") : L10n.t("share.copyPosterBtn"))
                            .font(.system(size: 12.5, weight: .bold))
                            .lineLimit(1)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8.5)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(
                                copiedPosterFeedback
                                    ? LinearGradient(colors: [Color(red: 0.05, green: 0.68, blue: 0.45), Color(red: 0.02, green: 0.56, blue: 0.37)], startPoint: .leading, endPoint: .trailing)
                                    : LinearGradient(colors: [PulseTheme.sidebarTop, PulseTheme.primary], startPoint: .leading, endPoint: .trailing)
                            )
                    )
                    .scaleEffect(copiedPosterFeedback ? 1.04 : 1.0)
                }
                .buttonStyle(.plain)
                .animation(.spring(response: 0.24, dampingFraction: 0.65), value: copiedPosterFeedback)

                SecondaryOutlineButton(title: L10n.t("share.savePosterBtn"), icon: "square.and.arrow.down") {
                    savePosterPNG()
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(PulseTheme.cardBorder, lineWidth: 1))
    }

    private func previewScale(for platform: SharePlatform) -> CGFloat {
        switch platform {
        case .wechat, .xiaohongshu, .threads: return 0.68
        case .douyin: return 0.60
        case .x, .reddit, .link: return 0.50
        }
    }

    private func renderPosterNSImage() -> NSImage? {
        let poster = ShareAchievementPosterView(
            platform: selectedPlatform,
            freedText: effectiveFreedText,
            referralCode: effectiveCode,
            qrURL: effectivePosterURL
        )
        let renderer = ImageRenderer(content: poster)
        renderer.scale = 2.5
        return renderer.nsImage
    }

    private func copyPosterImage() {
        guard let image = renderPosterNSImage(),
              let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            showSheetToast(L10n.t("share.renderFailed"), isError: true)
            return
        }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setData(pngData, forType: .png)
        pb.setData(tiff, forType: .tiff)
        flashCopyFeedback(.poster)
        showSheetToast(L10n.t("share.posterCopiedToast"))
    }

    private func savePosterPNG() {
        guard let image = renderPosterNSImage(),
              let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            showSheetToast(L10n.t("share.renderFailed"), isError: true)
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "PopMac-\(selectedPlatform.rawValue)-\(effectiveCode).png"
        panel.allowedContentTypes = [.png]
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try pngData.write(to: url, options: .atomic)
                showSheetToast(L10n.fmt("share.posterSavedToast", url.lastPathComponent))
            } catch {
                showSheetToast(error.localizedDescription, isError: true)
            }
        }
    }

    private func copyStringToPasteboard(_ text: String, toast: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
        showSheetToast(toast)
    }

    private func showSheetToast(_ text: String, isError: Bool = false) {
        sheetToastTask?.cancel()
        withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) {
            sheetToastText = text
            sheetToastIsError = isError
        }
        sheetToastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_300_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                sheetToastText = nil
            }
        }
    }

    private enum CopyFeedbackTarget {
        case link
        case copy
        case poster
    }

    private func flashCopyFeedback(_ target: CopyFeedbackTarget) {
        switch target {
        case .link:
            copiedLinkFeedback = true
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_800_000_000)
                copiedLinkFeedback = false
            }
        case .copy:
            copiedCopyFeedback = true
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_800_000_000)
                copiedCopyFeedback = false
            }
        case .poster:
            copiedPosterFeedback = true
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 1_800_000_000)
                copiedPosterFeedback = false
            }
        }
    }
}

// MARK: - Renderable Multi-Platform Poster View (SwiftUI ImageRenderer Target)

struct ShareAchievementPosterView: View {
    let platform: SharePlatform
    let freedText: String
    let referralCode: String
    let qrURL: String

    var body: some View {
        let qrImage = platform.includesQRCode ? PopMacQRGenerator.makeQRImage(from: qrURL, size: 220) : nil

        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.0, green: 0.78, blue: 0.49),
                    Color(red: 0.0, green: 0.62, blue: 0.39),
                    Color(red: 0.0, green: 0.43, blue: 0.28)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if platform.isLandscapePoster {
                landscapePoster(qrImage: qrImage)
            } else {
                verticalPoster(qrImage: qrImage)
            }
        }
        .frame(width: platform.posterSize.width, height: platform.posterSize.height)
    }

    private func verticalPoster(qrImage: NSImage?) -> some View {
        let isDouyin = platform == .douyin
        let isOverseasVertical = platform == .threads
        return VStack(alignment: .leading, spacing: isDouyin ? 16 : 12) {
            // Brand Header
            HStack(spacing: 10) {
                PopMacAppBadgeView(size: 36, frostedOnGreen: true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("PopMac AI")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundColor(.white)
                    Text(isOverseasVertical ? L10n.t("share.poster.tagline") : "原生 macOS 安全清理 · AI 判断能不能删")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.88))
                }
                Spacer()
            }

            // Achievement Card
            VStack(alignment: .leading, spacing: isDouyin ? 14 : 10) {
                Text(isOverseasVertical ? L10n.t("share.poster.badge") : "✨ Mac 深度体检战绩")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(PulseTheme.primaryDark)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(PulseTheme.primaryTint))

                Text(isOverseasVertical ? L10n.t("share.poster.headline") : "刚刚成功释放磁盘空间")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(PulseTheme.textPrimary)

                Text(verbatim: freedText)
                    .font(.system(size: isDouyin ? 54 : 48, weight: .black, design: .rounded))
                    .foregroundColor(PulseTheme.coral)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                VStack(alignment: .leading, spacing: isDouyin ? 10 : 7) {
                    if isOverseasVertical {
                        posterBullet(L10n.t("share.poster.b1"))
                        posterBullet(L10n.t("share.poster.b2"))
                        posterBullet(L10n.t("share.poster.b3"))
                        posterBullet(L10n.t("share.poster.b4"))
                    } else {
                        posterBullet("智能扫描系统 / 微信 / 钉钉 / Xcode 安全缓存")
                        posterBullet("90%+ 人脸校验相似照片，绝不误删回忆")
                        posterBullet("双击查看实时读写磁盘与跑流量进程")
                        posterBullet("内置 AI 解释能不能删，100% 本地不传文件")
                    }
                }
                .padding(.top, 4)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))

            Spacer(minLength: 4)

            // Bottom Share Footer (QR for WeChat/Threads, Clean Code-only Anti-Shadowban for Xiaohongshu & Douyin)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(
                        isOverseasVertical
                            ? L10n.t("share.poster.ctaQR")
                            : (platform.includesQRCode ? "✨ 扫码通过此链接免费使用" : "✨ 搜 popmac.app 免费使用")
                    )
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(Color(red: 1.0, green: 0.95, blue: 0.72))

                    Text(isOverseasVertical ? L10n.t("share.poster.codeLabel") : "专属分享码")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(.white.opacity(0.85))

                    Text(verbatim: referralCode)
                        .font(.system(size: 22, weight: .black, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 9).fill(Color.white.opacity(0.22)))

                    if platform.includesQRCode {
                        Text(verbatim: "popmac.app/?ref=\(referralCode)")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.white.opacity(0.86))
                            .lineLimit(1)
                    } else {
                        Text(isDouyin ? "MacBook 必备免费清理工具" : "小红书防限流封面 · 无二维码")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.84))
                    }
                }

                Spacer(minLength: 4)

                if let qrImage {
                    Image(nsImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 96, height: 96)
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.white))
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.16)))
        }
        .padding(isDouyin ? 22 : 18)
    }

    private func landscapePoster(qrImage: NSImage?) -> some View {
        let isChinese = L10n.shared.language == .zhHans || L10n.shared.language == .zhHant
        let useEnglishForXInCN = isChinese && platform == .x
        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    PopMacAppBadgeView(size: 28, frostedOnGreen: true)
                    Text(useEnglishForXInCN ? "PopMac AI · Native macOS Cleaner" : L10n.t("share.poster.landscapeTitle"))
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(useEnglishForXInCN ? "✨ Disk Space Reclaimed" : L10n.t("share.poster.badge"))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(PulseTheme.primaryDark)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(PulseTheme.primaryTint))

                    Text(verbatim: freedText)
                        .font(.system(size: 46, weight: .black, design: .rounded))
                        .foregroundColor(PulseTheme.coral)
                        .lineLimit(1)

                    posterBullet(useEnglishForXInCN ? "Smart Scan System, Browser, IM & Dev Caches" : L10n.t("share.poster.b1"))
                    posterBullet(useEnglishForXInCN ? "Built-in AI explains what's safe · 100% Local" : L10n.t("share.poster.b4"))
                    posterBullet(useEnglishForXInCN ? "90%+ Face-Aware Similar Photos & Live I/O" : L10n.t("share.poster.b2"))
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
            }

            VStack(spacing: 10) {
                if let qrImage {
                    Image(nsImage: qrImage)
                        .interpolation(.none)
                        .resizable()
                        .frame(width: 122, height: 122)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white))
                }
                Text(useEnglishForXInCN ? "Use PopMac for Free" : L10n.t("share.poster.ctaShort"))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color(red: 1.0, green: 0.95, blue: 0.72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(verbatim: referralCode)
                    .font(.system(size: 20, weight: .black, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 9).fill(Color.white.opacity(0.22)))
                Text(verbatim: "popmac.app/?ref=\(referralCode)")
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundColor(.white.opacity(0.88))
                    .lineLimit(1)
            }
            .padding(14)
            .frame(width: 176)
            .frame(maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.16)))
        }
        .padding(18)
    }

    private func posterBullet(_ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(PulseTheme.primary)
            Text(text)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundColor(PulseTheme.textPrimary.opacity(0.86))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}
