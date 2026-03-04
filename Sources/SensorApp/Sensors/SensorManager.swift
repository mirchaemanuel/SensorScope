import Foundation
import IOKit
import IOKit.hid

@MainActor
final class SensorManager: ObservableObject {
    @Published var acceleration = Vector3.zero
    @Published var gyroscope = Vector3.zero
    @Published var attitude = Attitude.zero

    private var accelManager: IOHIDManager?
    private var gyroManager: IOHIDManager?
    private let queue = DispatchQueue(label: "sensors", qos: .userInteractive)

    private var rawAccel = Vector3.zero
    private var rawGyro = Vector3.zero
    private var lastGyroTime: UInt64 = 0

    private let emaAlpha = 0.15
    private let gyroYawAlpha = 0.02
    private let complementaryAlpha = 0.98
    private let scaleFactor: Double = 65536.0

    func start() {
        accelManager = createManager(usagePage: 0xFF00, usage: 3) { [weak self] report in
            self?.handleAccel(report)
        }
        gyroManager = createManager(usagePage: 0xFF00, usage: 9) { [weak self] report in
            self?.handleGyro(report)
        }
    }

    func stop() {
        if let m = accelManager {
            IOHIDManagerClose(m, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        if let m = gyroManager {
            IOHIDManagerClose(m, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        accelManager = nil
        gyroManager = nil
    }

    // MARK: - IOKit HID Setup

    private func createManager(
        usagePage: Int,
        usage: Int,
        handler: @escaping @Sendable ([UInt8]) -> Void
    ) -> IOHIDManager? {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))

        let matching: [String: Any] = [
            kIOHIDDeviceUsagePageKey as String: usagePage,
            kIOHIDDeviceUsageKey as String: usage,
        ]
        IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)

        let result = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        guard result == kIOReturnSuccess else {
            print("Failed to open HID manager for usage \(usage): \(result)")
            return nil
        }

        let context = Unmanaged.passRetained(CallbackContext(handler: handler))
        IOHIDManagerRegisterInputReportCallback(
            manager,
            reportCallback,
            context.toOpaque()
        )

        return manager
    }

    // MARK: - Report Parsing

    private nonisolated func handleAccel(_ report: [UInt8]) {
        guard report.count >= 18 else { return }
        let raw = parseVector(from: report, scale: scaleFactor)

        Task { @MainActor [weak self] in
            guard let self else { return }
            self.rawAccel = self.rawAccel.emaSmoothed(with: raw, alpha: self.emaAlpha)
            self.acceleration = self.rawAccel
            self.updateAttitudeFromAccel()
        }
    }

    private nonisolated func handleGyro(_ report: [UInt8]) {
        guard report.count >= 18 else { return }
        let raw = parseVector(from: report, scale: scaleFactor)
        let now = mach_absolute_time()

        Task { @MainActor [weak self] in
            guard let self else { return }
            self.rawGyro = self.rawGyro.emaSmoothed(with: raw, alpha: self.emaAlpha)
            self.gyroscope = self.rawGyro

            if self.lastGyroTime != 0 {
                let dt = machTimeDelta(from: self.lastGyroTime, to: now)
                // Integrate yaw from gyro Z axis (degrees/s → radians)
                let yawRate = self.rawGyro.z * .pi / 180.0
                self.attitude.yaw += yawRate * dt * self.gyroYawAlpha
                // Normalize yaw to [-π, π]
                while self.attitude.yaw > .pi { self.attitude.yaw -= 2 * .pi }
                while self.attitude.yaw < -.pi { self.attitude.yaw += 2 * .pi }
            }
            self.lastGyroTime = now
        }
    }

    private func updateAttitudeFromAccel() {
        let a = rawAccel
        // Pitch = forward/back tilt (rotation around X axis), derived from Y acceleration
        // Roll = left/right tilt (rotation around Y axis), derived from X acceleration
        let accelPitch = atan2(a.y, -a.z)
        let accelRoll = atan2(a.x, sqrt(a.y * a.y + a.z * a.z))

        // Complementary filter: trust accelerometer for pitch/roll
        attitude.pitch = complementaryAlpha * attitude.pitch + (1 - complementaryAlpha) * accelPitch
        attitude.roll = complementaryAlpha * attitude.roll + (1 - complementaryAlpha) * accelRoll
    }

    // MARK: - Helpers

    private nonisolated func parseVector(from report: [UInt8], scale: Double) -> Vector3 {
        let x = readInt32LE(report, offset: 6)
        let y = readInt32LE(report, offset: 10)
        let z = readInt32LE(report, offset: 14)
        return Vector3(
            x: Double(x) / scale,
            y: Double(y) / scale,
            z: Double(z) / scale
        )
    }

    private nonisolated func readInt32LE(_ data: [UInt8], offset: Int) -> Int32 {
        guard offset + 4 <= data.count else { return 0 }
        return data.withUnsafeBufferPointer { buf in
            var value: Int32 = 0
            withUnsafeMutableBytes(of: &value) { dest in
                dest.copyBytes(from: UnsafeRawBufferPointer(
                    start: buf.baseAddress! + offset,
                    count: 4
                ))
            }
            return Int32(littleEndian: value)
        }
    }
}

// MARK: - Mach Time

private func machTimeDelta(from start: UInt64, to end: UInt64) -> Double {
    var info = mach_timebase_info_data_t()
    mach_timebase_info(&info)
    let elapsed = end - start
    let nanos = elapsed * UInt64(info.numer) / UInt64(info.denom)
    return Double(nanos) / 1_000_000_000
}

// MARK: - HID Callback

private final class CallbackContext: @unchecked Sendable {
    let handler: @Sendable ([UInt8]) -> Void
    init(handler: @escaping @Sendable ([UInt8]) -> Void) {
        self.handler = handler
    }
}

private func reportCallback(
    context: UnsafeMutableRawPointer?,
    result: IOReturn,
    sender: UnsafeMutableRawPointer?,
    type: IOHIDReportType,
    reportID: UInt32,
    report: UnsafeMutablePointer<UInt8>,
    reportLength: CFIndex
) {
    guard let context else { return }
    let ctx = Unmanaged<CallbackContext>.fromOpaque(context).takeUnretainedValue()
    let data = Array(UnsafeBufferPointer(start: report, count: reportLength))
    ctx.handler(data)
}
