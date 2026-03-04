import Foundation

struct Vector3: Sendable {
    var x: Double
    var y: Double
    var z: Double

    static let zero = Vector3(x: 0, y: 0, z: 0)

    func emaSmoothed(with new: Vector3, alpha: Double) -> Vector3 {
        Vector3(
            x: x + alpha * (new.x - x),
            y: y + alpha * (new.y - y),
            z: z + alpha * (new.z - z)
        )
    }
}

struct Attitude: Sendable {
    var pitch: Double  // radians
    var roll: Double   // radians
    var yaw: Double    // radians

    static let zero = Attitude(pitch: 0, roll: 0, yaw: 0)

    var pitchDegrees: Double { pitch * 180 / .pi }
    var rollDegrees: Double { roll * 180 / .pi }
    var yawDegrees: Double { yaw * 180 / .pi }
}
