import AppKit
import SwiftUI

/// Single source of truth for the PopMac brand mark ("P" + Pop Sparkle)
/// used consistently across the App Icon, Dock, Menu Bar, Popover, Sidebar & Settings.
enum PopMacBrandGeometry {
    /// Draws the unified PopMac monogram ("P" + upper-right 4-point Pop sparkle)
    /// into a CoreGraphics context within `rect` using standard UI (top-left origin) coordinates.
    static func drawMark(in ctx: CGContext, rect: CGRect, fillColor: CGColor) {
        ctx.saveGState()
        let scale = min(rect.width, rect.height) / 100.0
        let ox = rect.minX + (rect.width - 100.0 * scale) * 0.5
        let oy = rect.minY + (rect.height - 100.0 * scale) * 0.5
        ctx.translateBy(x: ox, y: oy)
        ctx.scaleBy(x: scale, y: scale)

        // 1. Bold geometric rounded "P" with even-odd circular counter (optically centered with sparkle)
        let pPath = CGMutablePath()
        let stemLeft: CGFloat = 11.5
        let stemRight: CGFloat = 27.5
        let stemCenterX: CGFloat = (stemLeft + stemRight) * 0.5
        let stemRadius: CGFloat = (stemRight - stemLeft) * 0.5 // 8.0
        let topY: CGFloat = 18.0
        let bowlCenterX: CGFloat = 40.0
        let bowlCenterY: CGFloat = 41.5
        let bowlOuterR: CGFloat = 23.5 // spans y: 18.0 ... 65.0, right edge x = 63.5
        let bowlInnerR: CGFloat = 10.4
        let stemBottomCenterY: CGFloat = 78.0 // bottom reaches y = 86.0
        let topLeftCornerR: CGFloat = 7.5

        // Outer silhouette of "P"
        pPath.move(to: CGPoint(x: stemLeft, y: topY + topLeftCornerR))
        pPath.addArc(
            center: CGPoint(x: stemLeft + topLeftCornerR, y: topY + topLeftCornerR),
            radius: topLeftCornerR,
            startAngle: .pi,
            endAngle: -.pi * 0.5,
            clockwise: false
        )
        pPath.addLine(to: CGPoint(x: bowlCenterX, y: topY))
        pPath.addArc(
            center: CGPoint(x: bowlCenterX, y: bowlCenterY),
            radius: bowlOuterR,
            startAngle: -.pi * 0.5,
            endAngle: .pi * 0.5,
            clockwise: false
        )
        pPath.addLine(to: CGPoint(x: stemRight, y: bowlCenterY + bowlOuterR))
        pPath.addLine(to: CGPoint(x: stemRight, y: stemBottomCenterY))
        pPath.addArc(
            center: CGPoint(x: stemCenterX, y: stemBottomCenterY),
            radius: stemRadius,
            startAngle: 0,
            endAngle: .pi,
            clockwise: false
        )
        pPath.closeSubpath()

        // Inner circular counter (punched via even-odd rule)
        pPath.addEllipse(in: CGRect(
            x: bowlCenterX - bowlInnerR,
            y: bowlCenterY - bowlInnerR,
            width: bowlInnerR * 2,
            height: bowlInnerR * 2
        ))

        ctx.setFillColor(fillColor)
        ctx.addPath(pPath)
        ctx.fillPath(using: .evenOdd)

        // 2. Crisp 4-point "Pop" Sparkle at upper-right (cleaner / AI / instant pop)
        let sparkle = sparklePath(center: CGPoint(x: 75.5, y: 23.5), radius: 13.5, innerRatio: 0.28)
        ctx.addPath(sparkle)
        ctx.fillPath()

        // 3. Subtle tiny secondary pop-dot below sparkle for playful balance
        let dotR: CGFloat = 4.0
        let dotCenter = CGPoint(x: 75.5, y: 45.5)
        ctx.fillEllipse(in: CGRect(
            x: dotCenter.x - dotR,
            y: dotCenter.y - dotR,
            width: dotR * 2,
            height: dotR * 2
        ))

        ctx.restoreGState()
    }

    static func sparklePath(center: CGPoint, radius r: CGFloat, innerRatio: CGFloat) -> CGPath {
        let p = CGMutablePath()
        let c = r * innerRatio
        p.move(to: CGPoint(x: center.x, y: center.y - r))
        p.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + c, y: center.y - c))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x + c, y: center.y + c))
        p.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - c, y: center.y + c))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x - c, y: center.y - c))
        p.closeSubpath()
        return p
    }

    /// Crisp Retina macOS menu bar template image (adapts automatically to Light & Dark menu bars).
    static let menuBarTemplateImage: NSImage = {
        let pointSize = NSSize(width: 17, height: 17)
        let img = NSImage(size: pointSize, flipped: true) { bounds in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            drawMark(in: ctx, rect: bounds.insetBy(dx: 0.5, dy: 0.5), fillColor: NSColor.black.cgColor)
            return true
        }
        img.isTemplate = true
        return img
    }()

    /// Crisp Retina emerald app-icon badge image for popovers / dialogs / inline branding.
    static func renderBrandMarkNSImage(size: CGFloat, color: NSColor) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size), flipped: true) { bounds in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            drawMark(in: ctx, rect: bounds, fillColor: color.cgColor)
            return true
        }
        img.isTemplate = false
        return img
    }
}

/// SwiftUI view for the unified PopMac vector mark ("P" + Pop Sparkle).
struct PopMacMarkView: View {
    var size: CGFloat = 18
    var color: Color = PulseTheme.primary

    var body: some View {
        Canvas { context, canvasSize in
            let rect = CGRect(origin: .zero, size: canvasSize)
            let scale = min(rect.width, rect.height) / 100.0
            let ox = (rect.width - 100.0 * scale) * 0.5
            let oy = (rect.height - 100.0 * scale) * 0.5

            var transform = CGAffineTransform(translationX: ox, y: oy)
            transform = transform.scaledBy(x: scale, y: scale)

            // Build P path (optically centered with sparkle)
            let pRaw = CGMutablePath()
            let stemLeft: CGFloat = 11.5
            let stemRight: CGFloat = 27.5
            let stemCenterX: CGFloat = 19.5
            let stemRadius: CGFloat = 8.0
            let topY: CGFloat = 18.0
            let bowlCenterX: CGFloat = 40.0
            let bowlCenterY: CGFloat = 41.5
            let bowlOuterR: CGFloat = 23.5
            let bowlInnerR: CGFloat = 10.4
            let stemBottomCenterY: CGFloat = 78.0
            let topLeftCornerR: CGFloat = 7.5

            pRaw.move(to: CGPoint(x: stemLeft, y: topY + topLeftCornerR))
            pRaw.addArc(
                center: CGPoint(x: stemLeft + topLeftCornerR, y: topY + topLeftCornerR),
                radius: topLeftCornerR,
                startAngle: .pi,
                endAngle: -.pi * 0.5,
                clockwise: false
            )
            pRaw.addLine(to: CGPoint(x: bowlCenterX, y: topY))
            pRaw.addArc(
                center: CGPoint(x: bowlCenterX, y: bowlCenterY),
                radius: bowlOuterR,
                startAngle: -.pi * 0.5,
                endAngle: .pi * 0.5,
                clockwise: false
            )
            pRaw.addLine(to: CGPoint(x: stemRight, y: bowlCenterY + bowlOuterR))
            pRaw.addLine(to: CGPoint(x: stemRight, y: stemBottomCenterY))
            pRaw.addArc(
                center: CGPoint(x: stemCenterX, y: stemBottomCenterY),
                radius: stemRadius,
                startAngle: 0,
                endAngle: .pi,
                clockwise: false
            )
            pRaw.closeSubpath()
            pRaw.addEllipse(in: CGRect(
                x: bowlCenterX - bowlInnerR,
                y: bowlCenterY - bowlInnerR,
                width: bowlInnerR * 2,
                height: bowlInnerR * 2
            ))

            if let scaledP = pRaw.copy(using: &transform) {
                context.fill(Path(scaledP), with: .color(color), style: FillStyle(eoFill: true))
            }

            let spRaw = PopMacBrandGeometry.sparklePath(
                center: CGPoint(x: 75.5, y: 23.5),
                radius: 13.5,
                innerRatio: 0.28
            )
            if let scaledSp = spRaw.copy(using: &transform) {
                context.fill(Path(scaledSp), with: .color(color))
            }

            let dotRect = CGRect(x: 75.5 - 4.0, y: 45.5 - 4.0, width: 8.0, height: 8.0).applying(transform)
            context.fill(Path(ellipseIn: dotRect), with: .color(color))
        }
        .frame(width: size, height: size)
    }
}

/// Emerald squircle App Icon badge (matches the macOS Dock AppIcon 1:1) for Popover headers & Sidebar.
struct PopMacAppBadgeView: View {
    var size: CGFloat = 32
    var frostedOnGreen: Bool = false

    var body: some View {
        ZStack {
            if frostedOnGreen {
                RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.24), Color.white.opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                            .stroke(Color.white.opacity(0.28), lineWidth: 0.8)
                    )
            } else {
                RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.04, green: 0.82, blue: 0.52),
                                Color(red: 0.00, green: 0.59, blue: 0.37)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                            .stroke(Color.white.opacity(0.22), lineWidth: 0.7)
                    )
                    .shadow(color: PulseTheme.primary.opacity(0.28), radius: 3, y: 1.5)
            }

            PopMacMarkView(size: size * 0.68, color: .white)
        }
        .frame(width: size, height: size)
    }
}
