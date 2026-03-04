import SwiftUI
import Foundation

struct AttitudeIndicatorView: View {
    let attitude: Attitude

    private let skyColor = Color(red: 0.2, green: 0.5, blue: 0.9)
    private let groundColor = Color(red: 0.55, green: 0.35, blue: 0.15)
    private let horizonColor = Color.white

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 4
            let pitchPixelsPerDeg: CGFloat = radius / 45.0

            // Clip to circle
            let clipCircle = Path(ellipseIn: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
            context.clip(to: clipCircle)

            // Rotate for roll
            let rollAngle = Angle(radians: -attitude.roll)
            var rotated = context
            rotated.translateBy(x: center.x, y: center.y)
            rotated.rotate(by: rollAngle)

            // Pitch offset
            let pitchOffset = CGFloat(attitude.pitchDegrees) * pitchPixelsPerDeg

            // Sky & ground
            let bigSize: CGFloat = radius * 4
            let skyRect = CGRect(x: -bigSize / 2, y: -bigSize + pitchOffset, width: bigSize, height: bigSize)
            let groundRect = CGRect(x: -bigSize / 2, y: pitchOffset, width: bigSize, height: bigSize)
            rotated.fill(Path(skyRect), with: .color(skyColor))
            rotated.fill(Path(groundRect), with: .color(groundColor))

            // Horizon line
            var horizonPath = Path()
            horizonPath.move(to: CGPoint(x: -bigSize / 2, y: pitchOffset))
            horizonPath.addLine(to: CGPoint(x: bigSize / 2, y: pitchOffset))
            rotated.stroke(horizonPath, with: .color(horizonColor), lineWidth: 2)

            // Pitch scale
            for deg in stride(from: -80, through: 80, by: 10) {
                guard deg != 0 else { continue }
                let y = pitchOffset - CGFloat(deg) * pitchPixelsPerDeg
                let tickW: CGFloat = abs(deg) % 20 == 0 ? 40 : 20
                var tick = Path()
                tick.move(to: CGPoint(x: -tickW, y: y))
                tick.addLine(to: CGPoint(x: tickW, y: y))
                rotated.stroke(tick, with: .color(.white.opacity(0.7)), lineWidth: 1)

                if abs(deg) % 20 == 0 {
                    let text = Text("\(deg)°").font(.system(size: 9)).foregroundColor(.white)
                    rotated.draw(text, at: CGPoint(x: tickW + 16, y: y))
                    rotated.draw(text, at: CGPoint(x: -tickW - 16, y: y))
                }
            }

            // End rotated context — draw fixed elements with original context
            // Roll arc at top
            var ctx2 = context
            ctx2.clip(to: clipCircle)
            ctx2.translateBy(x: center.x, y: center.y)

            let arcRadius = radius - 12
            for deg in [-90, -60, -30, -20, -10, 0, 10, 20, 30, 60, 90] as [Int] {
                let angle = Angle(degrees: Double(deg) - 90)
                let length: CGFloat = deg % 30 == 0 ? 14 : 8
                let rad = CGFloat(angle.radians)
                let outerPt = CGPoint(
                    x: CoreGraphics.cos(rad) * arcRadius,
                    y: CoreGraphics.sin(rad) * arcRadius
                )
                let innerPt = CGPoint(
                    x: CoreGraphics.cos(rad) * (arcRadius - length),
                    y: CoreGraphics.sin(rad) * (arcRadius - length)
                )
                var tick = Path()
                tick.move(to: outerPt)
                tick.addLine(to: innerPt)
                ctx2.stroke(tick, with: .color(.white), lineWidth: deg == 0 ? 2 : 1)
            }

            // Roll pointer (triangle at current roll)
            let rollDeg = -attitude.rollDegrees
            let pRad = CGFloat(Angle(degrees: rollDeg - 90).radians)
            let triTip = CGPoint(
                x: CoreGraphics.cos(pRad) * (arcRadius - 14),
                y: CoreGraphics.sin(pRad) * (arcRadius - 14)
            )
            let lRad = CGFloat(Angle(degrees: rollDeg - 90 - 3).radians)
            let rRad = CGFloat(Angle(degrees: rollDeg - 90 + 3).radians)
            let triLeft = CGPoint(
                x: CoreGraphics.cos(lRad) * arcRadius,
                y: CoreGraphics.sin(lRad) * arcRadius
            )
            let triRight = CGPoint(
                x: CoreGraphics.cos(rRad) * arcRadius,
                y: CoreGraphics.sin(rRad) * arcRadius
            )
            var triangle = Path()
            triangle.move(to: triTip)
            triangle.addLine(to: triLeft)
            triangle.addLine(to: triRight)
            triangle.closeSubpath()
            ctx2.fill(triangle, with: .color(.yellow))

            // Fixed airplane symbol at center
            let wingW: CGFloat = 50
            let wingH: CGFloat = 3
            var airplane = Path()
            // Left wing
            airplane.addRect(CGRect(x: -wingW - 6, y: -wingH / 2, width: wingW, height: wingH))
            // Right wing
            airplane.addRect(CGRect(x: 6, y: -wingH / 2, width: wingW, height: wingH))
            // Center dot
            airplane.addEllipse(in: CGRect(x: -5, y: -5, width: 10, height: 10))
            ctx2.fill(airplane, with: .color(.yellow))
            ctx2.stroke(airplane, with: .color(.black), lineWidth: 1)

            // Border circle
            let border = context
            border.stroke(clipCircle, with: .color(.gray), lineWidth: 3)

            // Heading/yaw indicator at bottom
            let yawText = Text(String(format: "HDG %.0f°", attitude.yawDegrees))
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(.green)
            context.draw(yawText, at: CGPoint(x: center.x, y: center.y + radius + 18))
        }
        .aspectRatio(1, contentMode: .fit)
    }
}
