import SwiftUI

struct AccelerometerView: View {
    let acceleration: Vector3

    private let maxG: Double = 2.0

    var body: some View {
        VStack(spacing: 8) {
            axisBar(label: "X", value: acceleration.x, color: .red)
            axisBar(label: "Y", value: acceleration.y, color: .green)
            axisBar(label: "Z", value: acceleration.z, color: .blue)
        }
        .padding()
    }

    private func axisBar(label: String, value: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(color)
                .frame(width: 20, alignment: .trailing)

            GeometryReader { geo in
                let width = geo.size.width
                let center = width / 2
                let clampedValue = max(-maxG, min(maxG, value))
                let barWidth = CGFloat(abs(clampedValue) / maxG) * center

                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white.opacity(0.1))

                    // Center line
                    Rectangle()
                        .fill(Color.white.opacity(0.3))
                        .frame(width: 1)
                        .position(x: center, y: geo.size.height / 2)

                    // Value bar
                    RoundedRectangle(cornerRadius: 2)
                        .fill(color.opacity(0.8))
                        .frame(width: barWidth)
                        .offset(x: clampedValue >= 0 ? center : center - barWidth)
                }
            }
            .frame(height: 20)

            Text(String(format: "%+.3f g", value))
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.8))
                .frame(width: 80, alignment: .leading)
        }
    }
}
