import SwiftUI

struct ContentView: View {
    @StateObject private var sensorManager = SensorManager()

    var body: some View {
        HStack(spacing: 0) {
            // Left: Attitude indicator + accelerometer
            VStack(spacing: 12) {
                Text("MacBook Sensor Monitor")
                    .font(.system(size: 16, weight: .semibold, design: .monospaced))
                    .foregroundColor(.green)

                AttitudeIndicatorView(attitude: sensorManager.attitude)
                    .frame(maxWidth: 280, maxHeight: 280)

                HStack(spacing: 20) {
                    readout("PITCH", value: sensorManager.attitude.pitchDegrees)
                    readout("ROLL", value: sensorManager.attitude.rollDegrees)
                    readout("YAW", value: sensorManager.attitude.yawDegrees)
                }

                Divider().background(Color.gray)

                Text("Accelerometer")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.7))

                AccelerometerView(acceleration: sensorManager.acceleration)

                Spacer()
            }
            .padding()
            .frame(width: 360)

            Divider().background(Color.gray)

            // Right: 3D gyroscope view
            VStack(spacing: 8) {
                Text("3D Orientation")
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.top, 8)

                Gyroscope3DView(attitude: sensorManager.attitude)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Gyro rates
                HStack(spacing: 16) {
                    gyroRate("X", value: sensorManager.gyroscope.x, color: .red)
                    gyroRate("Y", value: sensorManager.gyroscope.y, color: .green)
                    gyroRate("Z", value: sensorManager.gyroscope.z, color: .blue)
                }
                .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 800, minHeight: 550)
        .background(Color(white: 0.1))
        .onAppear { sensorManager.start() }
        .onDisappear { sensorManager.stop() }
    }

    private func readout(_ label: String, value: Double) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(.gray)
            Text(String(format: "%.1f°", value))
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(.green)
        }
    }

    private func gyroRate(_ axis: String, value: Double, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(axis)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            Text(String(format: "%.1f °/s", value))
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white.opacity(0.8))
        }
    }
}
