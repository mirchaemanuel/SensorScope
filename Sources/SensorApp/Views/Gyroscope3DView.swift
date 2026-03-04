import SwiftUI
import SceneKit

struct Gyroscope3DView: NSViewRepresentable {
    let attitude: Attitude

    func makeNSView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.scene = context.coordinator.scene
        scnView.backgroundColor = .clear
        scnView.antialiasingMode = .multisampling4X
        scnView.allowsCameraControl = false
        return scnView
    }

    func updateNSView(_ scnView: SCNView, context: Context) {
        let node = context.coordinator.laptopNode
        // Sensor → SceneKit mapping:
        // Sensor pitch (tilt forward/back)  → SceneKit X (rotation around left-right axis)
        // Sensor yaw   (rotate flat)        → SceneKit Y (rotation around vertical axis)
        // Sensor roll  (tilt left/right)    → SceneKit Z (rotation around forward-back axis)
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.05
        node.eulerAngles = SCNVector3(
            Float(-attitude.pitch),
            Float(-attitude.yaw),
            Float(-attitude.roll)
        )
        SCNTransaction.commit()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    class Coordinator {
        let scene: SCNScene
        let laptopNode: SCNNode

        init() {
            scene = SCNScene()
            scene.background.contents = NSColor(white: 0.1, alpha: 1)

            // Camera — slightly above, looking down at the laptop
            let camera = SCNCamera()
            camera.fieldOfView = 35
            let cameraNode = SCNNode()
            cameraNode.camera = camera
            cameraNode.position = SCNVector3(0, 3.5, 5)
            cameraNode.look(at: SCNVector3(0, 0.3, 0))
            scene.rootNode.addChildNode(cameraNode)

            // Lighting — 3-point setup
            let ambientLight = SCNNode()
            ambientLight.light = SCNLight()
            ambientLight.light!.type = .ambient
            ambientLight.light!.color = NSColor(white: 0.5, alpha: 1)
            scene.rootNode.addChildNode(ambientLight)

            // Key light (main, from upper-front-right)
            let keyLight = SCNNode()
            keyLight.light = SCNLight()
            keyLight.light!.type = .directional
            keyLight.light!.color = NSColor(white: 1.0, alpha: 1)
            keyLight.light!.intensity = 1200
            keyLight.light!.castsShadow = true
            keyLight.eulerAngles = SCNVector3(-Float.pi / 3, Float.pi / 4, 0)
            scene.rootNode.addChildNode(keyLight)

            // Fill light (softer, from upper-front-left)
            let fillLight = SCNNode()
            fillLight.light = SCNLight()
            fillLight.light!.type = .directional
            fillLight.light!.color = NSColor(white: 0.7, alpha: 1)
            fillLight.light!.intensity = 600
            fillLight.eulerAngles = SCNVector3(-Float.pi / 4, -Float.pi / 3, 0)
            scene.rootNode.addChildNode(fillLight)

            // Rim/back light (subtle edge highlight)
            let rimLight = SCNNode()
            rimLight.light = SCNLight()
            rimLight.light!.type = .directional
            rimLight.light!.color = NSColor(red: 0.6, green: 0.7, blue: 0.9, alpha: 1)
            rimLight.light!.intensity = 400
            rimLight.eulerAngles = SCNVector3(Float.pi / 6, Float.pi, 0)
            scene.rootNode.addChildNode(rimLight)

            // Build laptop model
            laptopNode = SCNNode()

            // === BASE (bottom half with keyboard) ===
            let baseGeo = SCNBox(width: 3.0, height: 0.08, length: 2.0, chamferRadius: 0.04)
            let baseMat = SCNMaterial()
            baseMat.diffuse.contents = NSColor(white: 0.35, alpha: 1)
            baseMat.metalness.contents = 0.9
            baseMat.roughness.contents = 0.25
            baseGeo.materials = [baseMat]
            let baseNode = SCNNode(geometry: baseGeo)
            laptopNode.addChildNode(baseNode)

            // Keyboard area
            let kbGeo = SCNBox(width: 2.5, height: 0.01, length: 1.2, chamferRadius: 0.02)
            kbGeo.firstMaterial?.diffuse.contents = NSColor(white: 0.12, alpha: 1)
            let kbNode = SCNNode(geometry: kbGeo)
            kbNode.position = SCNVector3(0, 0.05, -0.05)
            laptopNode.addChildNode(kbNode)

            // Trackpad
            let tpGeo = SCNBox(width: 0.9, height: 0.005, length: 0.55, chamferRadius: 0.02)
            tpGeo.firstMaterial?.diffuse.contents = NSColor(white: 0.18, alpha: 1)
            let tpNode = SCNNode(geometry: tpGeo)
            tpNode.position = SCNVector3(0, 0.05, 0.55)
            laptopNode.addChildNode(tpNode)

            // === SCREEN (hinged at back edge, opens toward user) ===
            let screenHinge = SCNNode()
            // Hinge at back edge of base
            screenHinge.position = SCNVector3(0, 0.04, -1.0)
            // Rotate screen open ~110° around X axis
            screenHinge.eulerAngles = SCNVector3(-Float.pi / 2.2, 0, 0)

            // Screen panel (lid)
            let screenGeo = SCNBox(width: 3.0, height: 0.05, length: 2.0, chamferRadius: 0.04)
            let screenMat = SCNMaterial()
            screenMat.diffuse.contents = NSColor(white: 0.35, alpha: 1)
            screenMat.metalness.contents = 0.9
            screenMat.roughness.contents = 0.25
            screenGeo.materials = [screenMat]
            let screenNode = SCNNode(geometry: screenGeo)
            // Pivot is at bottom edge, screen extends upward
            screenNode.position = SCNVector3(0, 0, 1.0)

            // Display surface — SCNPlane faces +Z by default
            // We need it on the inner face of the screen (facing the user/keyboard)
            let displayGeo = SCNPlane(width: 2.6, height: 1.7)
            let displayMat = SCNMaterial()
            displayMat.diffuse.contents = NSColor(red: 0.08, green: 0.12, blue: 0.22, alpha: 1)
            displayMat.emission.contents = NSColor(red: 0.15, green: 0.2, blue: 0.4, alpha: 1)
            displayMat.emission.intensity = 1.5
            displayMat.isDoubleSided = true
            displayGeo.materials = [displayMat]
            let displayNode = SCNNode(geometry: displayGeo)
            // Place on the inner face (+Y side of the screen box, facing keyboard)
            // The screen box is oriented with its length along Z, so inner face = +Y
            // SCNPlane default normal is +Z, rotate -90° around X to face +Y
            displayNode.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
            displayNode.position = SCNVector3(0, 0.03, 0)
            screenNode.addChildNode(displayNode)

            screenHinge.addChildNode(screenNode)
            laptopNode.addChildNode(screenHinge)

            // === REFERENCE AXES (fixed to laptop) ===
            func makeAxis(color: NSColor, dx: Float, dy: Float, dz: Float) -> SCNNode {
                let len: CGFloat = 0.5
                let cyl = SCNCylinder(radius: 0.015, height: len)
                let mat = SCNMaterial()
                mat.diffuse.contents = color
                mat.emission.contents = color
                cyl.materials = [mat]
                let node = SCNNode(geometry: cyl)
                if dx != 0 {
                    node.eulerAngles = SCNVector3(0, 0, -Float.pi / 2)
                } else if dz != 0 {
                    node.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
                }
                let h = Float(len) / 2
                node.position = SCNVector3(dx * h, dy * h, dz * h)

                // Arrow tip
                let cone = SCNCone(topRadius: 0, bottomRadius: 0.04, height: 0.1)
                cone.materials = [mat]
                let tip = SCNNode(geometry: cone)
                tip.position = SCNVector3(dx * h * 2, dy * h * 2, dz * h * 2)
                if dx != 0 {
                    tip.eulerAngles = SCNVector3(0, 0, dx > 0 ? -Float.pi / 2 : Float.pi / 2)
                } else if dz != 0 {
                    tip.eulerAngles = SCNVector3(dz > 0 ? Float.pi / 2 : -Float.pi / 2, 0, 0)
                }
                let parent = SCNNode()
                parent.addChildNode(node)
                parent.addChildNode(tip)
                return parent
            }

            let axesNode = SCNNode()
            axesNode.addChildNode(makeAxis(color: .systemRed, dx: 1, dy: 0, dz: 0))
            axesNode.addChildNode(makeAxis(color: .systemGreen, dx: 0, dy: 1, dz: 0))
            axesNode.addChildNode(makeAxis(color: .systemBlue, dx: 0, dy: 0, dz: 1))
            axesNode.position = SCNVector3(-1.8, 0, 1.3)
            laptopNode.addChildNode(axesNode)

            scene.rootNode.addChildNode(laptopNode)

            // Floor for shadow/reference
            let floor = SCNFloor()
            floor.reflectivity = 0.05
            floor.firstMaterial?.diffuse.contents = NSColor(white: 0.12, alpha: 1)
            let floorNode = SCNNode(geometry: floor)
            floorNode.position = SCNVector3(0, -1.5, 0)
            scene.rootNode.addChildNode(floorNode)
        }
    }
}
