# SensorScope

Real-time MacBook accelerometer and gyroscope visualizer built with SwiftUI and SceneKit.

SensorScope reads raw sensor data from the MacBook's built-in IMU (Inertial Measurement Unit) via IOKit HID and renders it through three synchronized views: an aircraft-style attitude indicator, 3D laptop orientation model, and live acceleration bar charts.

![macOS](https://img.shields.io/badge/macOS-14.0+-blue) ![Swift](https://img.shields.io/badge/Swift-5.9+-orange) ![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-required-green)

<p align="center">
  <img src="assets/screenshot.png" alt="SensorScope Screenshot" width="800">
</p>

## Features

- **Attitude Indicator** — Flight instrument-style artificial horizon with pitch ladder, roll scale, and heading readout
- **3D Orientation** — SceneKit laptop model that mirrors your MacBook's physical orientation in real-time, with 3-point lighting and reference axes
- **Acceleration Charts** — Horizontal bar charts for X/Y/Z acceleration (range: ±2g)
- **Sensor Fusion** — Complementary filter blending accelerometer and gyroscope data for stable orientation estimation
- **EMA Smoothing** — Exponential Moving Average filter to reduce sensor noise

## How It Works

```
IOKit HID Reports → Parse Int32LE (offsets 6,10,14) → Scale (/65536)
    ↓                                                        ↓
Accelerometer ──→ EMA Smoothing ──→ Pitch/Roll (atan2) ──→ Complementary Filter ──→ Attitude
Gyroscope     ──→ EMA Smoothing ──→ Yaw Integration    ──↗                          ↓
                                                                          SwiftUI / SceneKit
```

The sensor fusion uses a **complementary filter** (98% gyro / 2% accelerometer) for pitch and roll, while yaw is derived from gyroscope integration only (no magnetometer available).

## Requirements

- macOS 14.0+ (Sonoma or later)
- Apple Silicon MacBook with built-in motion sensors
- Swift 5.9+

> **Note:** Not all MacBooks have built-in accelerometer/gyroscope sensors. The app accesses vendor-specific HID devices (usagePage `0xFF00`) which are available on recent Apple Silicon MacBooks.

## Build & Run

```bash
swift build
swift run SensorScope
```

Or open the package in Xcode:

```bash
open Package.swift
```

## Project Structure

```
Sources/SensorApp/
├── SensorApp.swift              # App entry point
├── ContentView.swift            # Main two-panel layout
├── Sensors/
│   ├── SensorData.swift         # Vector3 and Attitude data models
│   └── SensorManager.swift      # IOKit HID sensor access + fusion
└── Views/
    ├── AttitudeIndicatorView.swift   # 2D artificial horizon (Canvas)
    ├── Gyroscope3DView.swift         # 3D laptop model (SceneKit)
    └── AccelerometerView.swift       # Acceleration bar charts
```

## Technical Details

| Component | Details |
|---|---|
| Sensor Interface | IOKit HID (`IOHIDManager`) with raw report callbacks |
| Data Format | 18-byte reports, Int32 little-endian at offsets 6/10/14 |
| Scale Factor | 65536 (16-bit fixed-point) |
| Smoothing | EMA with α=0.15 |
| Sensor Fusion | Complementary filter (α=0.98 gyro, 0.02 accel) |
| 3D Rendering | SceneKit with procedural laptop model |
| Update Rate | Native sensor frequency (~200 Hz) |

## Known Limitations

- **Yaw drift** — Without a magnetometer, yaw slowly drifts over time from gyroscope integration
- **Hardware-specific** — HID device IDs are vendor-specific and may vary across MacBook models
- **No calibration** — Filter parameters are fixed; no runtime calibration UI

## License

MIT
