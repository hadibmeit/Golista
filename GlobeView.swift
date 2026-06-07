import SwiftUI
import SceneKit
import CoreLocation

struct GlobeView: UIViewRepresentable {
    struct Pin: Equatable {
        let coordinate: CLLocationCoordinate2D
        let color: UIColor
        let id: String
        
        static func == (lhs: Pin, rhs: Pin) -> Bool {
            return lhs.id == rhs.id
        }
    }
    
    @Binding var pins: [Pin]
    @Binding var focusCoordinate: CLLocationCoordinate2D?
    
    // Visual tuning
    var sphereRadius: CGFloat = 1.0
    var showsAtmosphere: Bool = true
    
    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = UIColor.clear
        view.allowsCameraControl = false // we implement gestures ourselves for consistent feel
        view.scene = makeScene()
        addGestures(to: view, context: context)
        return view
    }
    
    func updateUIView(_ scnView: SCNView, context: Context) {
        guard let scene = scnView.scene else { return }
        // Update pins
        updatePins(in: scene)
        // Focus camera if requested
        if let target = focusCoordinate {
            focus(on: target, in: scnView)
            // Clear focus so it only triggers once per assignment
            DispatchQueue.main.async {
                context.coordinator.clearFocus()
            }
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(focusCoordinate: $focusCoordinate)
    }
    
    // MARK: - Scene setup
    
    private func makeScene() -> SCNScene {
        let scene = SCNScene()
        
        // Sphere (Earth)
        let sphere = SCNSphere(radius: sphereRadius)
        sphere.segmentCount = 192
        
        // Texture must be an equirectangular map named "EarthTexture" in Assets or the bundle
        let material = SCNMaterial()
        if let img = UIImage(named: "EarthTexture") {
            material.diffuse.contents = img
        } else {
            material.diffuse.contents = UIColor.systemTeal // fallback
        }
        material.locksAmbientWithDiffuse = true
        sphere.firstMaterial = material
        
        let earthNode = SCNNode(geometry: sphere)
        earthNode.name = "earth"
        scene.rootNode.addChildNode(earthNode)
        
        // Atmosphere (optional subtle halo)
        if showsAtmosphere {
            let atmSphere = SCNSphere(radius: sphereRadius * 1.01)
            atmSphere.segmentCount = 128
            let atmMat = SCNMaterial()
            atmMat.diffuse.contents = UIColor.white.withAlphaComponent(0.02)
            atmMat.emission.contents = UIColor.white.withAlphaComponent(0.1)
            atmMat.isDoubleSided = true
            atmMat.writesToDepthBuffer = false
            atmSphere.firstMaterial = atmMat
            let atmNode = SCNNode(geometry: atmSphere)
            earthNode.addChildNode(atmNode)
        }
        
        // Camera
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zFar = 1000
        cameraNode.position = SCNVector3(0, 0, 3.0) // back the camera up
        cameraNode.name = "camera"
        scene.rootNode.addChildNode(cameraNode)
        
        // Light
        let lightNode = SCNNode()
        let light = SCNLight()
        light.type = .directional
        light.color = UIColor.white
        lightNode.light = light
        lightNode.eulerAngles = SCNVector3(-Float.pi/3, Float.pi/3, 0)
        scene.rootNode.addChildNode(lightNode)
        
        // Ambient light
        let ambient = SCNNode()
        let ambLight = SCNLight()
        ambLight.type = .ambient
        ambLight.color = UIColor(white: 0.25, alpha: 1.0)
        ambient.light = ambLight
        scene.rootNode.addChildNode(ambient)
        
        return scene
    }
    
    private func updatePins(in scene: SCNScene) {
        guard let earth = scene.rootNode.childNode(withName: "earth", recursively: false) else { return }
        // Remove existing pins
        earth.childNodes
            .filter { $0.name?.hasPrefix("pin_") == true }
            .forEach { $0.removeFromParentNode() }
        
        // Add pins
        for pin in pins {
            let node = makePinNode(color: pin.color)
            node.name = "pin_\(pin.id)"
            let pos = positionOnSphere(for: pin.coordinate, radius: sphereRadius)
            node.position = pos
            // Orient the pin so it points outward from the sphere surface
            node.look(at: SCNVector3(pos.x * 2, pos.y * 2, pos.z * 2))
            earth.addChildNode(node)
        }
    }
    
    // MARK: - Gestures
    
    private func addGestures(to view: SCNView, context: Context) {
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePinch(_:)))
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(pinch)
        context.coordinator.attach(view: view)
    }
    
    // MARK: - Helpers
    
    private func makePinNode(color: UIColor) -> SCNNode {
        // Simple pin: small cylinder + sphere
        let stem = SCNCylinder(radius: 0.005, height: 0.08)
        let head = SCNSphere(radius: 0.015)
        let stemMat = SCNMaterial()
        stemMat.diffuse.contents = color
        stem.firstMaterial = stemMat
        let headMat = SCNMaterial()
        headMat.diffuse.contents = color
        head.firstMaterial = headMat
        
        let stemNode = SCNNode(geometry: stem)
        stemNode.position = SCNVector3(0, 0.045, 0)
        let headNode = SCNNode(geometry: head)
        headNode.position = SCNVector3(0, 0.09, 0)
        
        let pinRoot = SCNNode()
        pinRoot.addChildNode(stemNode)
        pinRoot.addChildNode(headNode)
        return pinRoot
    }
    
    private func positionOnSphere(for coordinate: CLLocationCoordinate2D, radius: CGFloat) -> SCNVector3 {
        // Latitude (φ) and longitude (λ) in radians
        let lat = Float(coordinate.latitude * .pi / 180)
        let lon = Float(coordinate.longitude * .pi / 180)
        // Equirectangular to 3D
        let x = Float(radius) * cos(lat) * cos(lon)
        let y = Float(radius) * sin(lat)
        let z = Float(radius) * cos(lat) * sin(lon)
        return SCNVector3(x, y, z)
    }
    
    private func focus(on coordinate: CLLocationCoordinate2D, in view: SCNView) {
        guard let earth = view.scene?.rootNode.childNode(withName: "earth", recursively: false) else { return }
        // Compute target direction vector
        let _ = positionOnSphere(for: coordinate, radius: sphereRadius)
        // Rotate earth so that the target position faces the camera (rough alignment around Y and X)
        // Convert desired lon/lat to yaw/pitch rotations on the earth node
        // We want longitude to rotate around Y, latitude around X (negative to bring point to front)
        let latRad = CGFloat(coordinate.latitude * .pi / 180)
        let lonRad = CGFloat(coordinate.longitude * .pi / 180)
        // Bring the point to the front (0, 0, +radius) by rotating the earth inversely
        let action = SCNAction.rotateTo(x: -latRad, y: -lonRad, z: 0, duration: 0.6, usesShortestUnitArc: true)
        earth.runAction(action)
    }
    
    // MARK: - Coordinator
    
    final class Coordinator: NSObject {
        private weak var view: SCNView?
        private var lastPanPoint: CGPoint?
        private var rotation = SCNVector3Zero
        private var currentScale: Float = 1.0
        private var earthNode: SCNNode? { view?.scene?.rootNode.childNode(withName: "earth", recursively: false) }
        @Binding var focusCoordinate: CLLocationCoordinate2D?
        
        init(focusCoordinate: Binding<CLLocationCoordinate2D?>) {
            _focusCoordinate = focusCoordinate
        }
        
        func attach(view: SCNView) {
            self.view = view
        }
        
        func clearFocus() {
            focusCoordinate = nil
        }
        
        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let earth = earthNode else { return }
            let translation = gesture.translation(in: gesture.view)
            switch gesture.state {
            case .began:
                lastPanPoint = translation
            case .changed:
                let dx = Float((translation.x - (lastPanPoint?.x ?? 0)) / 150.0)
                let dy = Float((translation.y - (lastPanPoint?.y ?? 0)) / 150.0)
                // Update earth rotation (around Y for horizontal, around X for vertical)
                earth.eulerAngles.y -= dx
                earth.eulerAngles.x -= dy
                lastPanPoint = translation
            default:
                lastPanPoint = nil
            }
        }
        
        @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
            guard let camera = view?.scene?.rootNode.childNode(withName: "camera", recursively: false) else { return }
            switch gesture.state {
            case .changed, .began:
                let delta = Float(gesture.scale)
                // Move camera closer/farther along Z
                var z = camera.position.z / delta
                z = max(1.6, min(6.0, z)) // clamp zoom
                camera.position.z = z
                gesture.scale = 1.0
            default:
                break
            }
        }
    }
}
