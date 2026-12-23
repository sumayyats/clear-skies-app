import SwiftUI
import RealityKit

// The 3D ball itself, drawn with RealityKit: a sphere wearing the painted texture
// (Natural Earth land in our palette), seen through a virtual camera.
//
// Every frame RealityKit draws ("scene update"), it:
//  1. points the ball and places the camera from `GlobeMotion`, and
//  2. asks itself where each pin's city lands on screen, and hands those points to SwiftUI.
// Because the same renderer both draws the map and places the pins, they can't drift apart.

struct GlobeSceneView: View {
    let motion: GlobeMotion
    var textureName: String = "GlobeClearDay"

    /// What the ball wears now. A new theme only changes this. The 3D view itself is never rebuilt:
    /// two rebuilds at the same time could leave the new one without its frame updates, and so blank.
    @State private var paint: UnlitMaterial?
    @State private var paintName: String?        // which theme's texture that is
    @Environment(\.scenePhase) private var phase
    private static let ballName = "ball"

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            // This scene is one unlit ball: switch off the camera effects we don't use (less GPU work).
            content.renderingEffects.depthOfField = .disabled
            content.renderingEffects.motionBlur = .disabled
            content.renderingEffects.cameraGrain = .disabled

            let globe = Entity()
            let sphere = ModelEntity(mesh: .generateSphere(radius: 1), materials: [])
            sphere.name = Self.ballName
            Self.dress(sphere, in: paint)      // if iOS ever makes this scene again, the ball is dressed from the start
            // Lines the painted map up with our latitude/longitude maths.
            sphere.orientation = simd_quatf(angle: Float(GlobeMath.textureYawOffset), axis: [0, 1, 0])
            globe.addChild(sphere)
            content.add(globe)

            let camera = PerspectiveCamera()
            camera.camera.fieldOfViewInDegrees = Float(GlobeCamera.fovY * 180 / .pi)
            content.add(camera)

            let projector = content   // keeps RealityKit's "where is this on screen?" helper
            var applied: GlobeCamera?
            var appliedSize: CGSize = .zero
            motion.subscription = content.subscribe(to: SceneEvents.Update.self) { _ in
                let now = Date()
                let live = motion.live(at: now)
                // Nothing moved since the last frame? Then there is nothing to update.
                if live == applied && motion.size == appliedSize && !motion.needsProjection && !motion.projectionIsLate { return }
                let distance = Float(live.distance(in: motion.size))
                globe.orientation = GlobeMath.orientation(yaw: live.yaw, pitch: live.pitch)
                camera.position = [0, 0, distance]
                applied = live
                appliedSize = motion.size
                project(live: live, distance: distance, now: now, globe: globe, projector: projector)
            }
        } update: { [paint = paint] content in
            // Runs when `paint` changes: dress the same ball in the new texture.
            if let ball = content.entities.compactMap({ $0.findEntity(named: Self.ballName) }).first as? ModelEntity {
                Self.dress(ball, in: paint)
            }
        }
        // Picking another theme cancels a load that is still busy, and a late one is thrown away,
        // so the globe always ends up in the theme you picked last.
        // Nothing loads while the app is in the background: iOS then briefly switches it to dark and back to take
        // its two pictures for the app switcher, and the graphics chip is off limits. Coming back checks again.
        .task(id: Wanted(name: textureName, inBackground: phase == .background)) {
            guard phase != .background, paintName != textureName else { return }
            let name = textureName
            let loaded = await Self.loadPaint(name)
            guard !Task.isCancelled else { return }
            if let loaded {
                paint = loaded
                paintName = name
            } else if paint == nil {
                var plain = UnlitMaterial(applyPostProcessToneMap: false)      // better a plain blue ball than none
                plain.color = .init(tint: UIColor(CSPalette.sky400))
                paint = plain
            }
            motion.hasMap = true
        }
        .accessibilityHidden(true)   // pins and the list carry the information for VoiceOver
    }

    private struct Wanted: Equatable {
        let name: String
        let inBackground: Bool
    }

    /// Puts the texture on the ball. Until the first one is ready the ball stays hidden.
    private static func dress(_ ball: ModelEntity, in paint: UnlitMaterial?) {
        ball.isEnabled = paint != nil
        if let paint { ball.model?.materials = [paint] }
    }

    /// The painted map as a material. Tries three times; nil means it didn't work (the globe keeps what it wears).
    private static func loadPaint(_ name: String) async -> UnlitMaterial? {
        // No tone mapping: the globe shows exactly the colours painted in the texture.
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        for _ in 1...3 where !Task.isCancelled {
            if let cgImage = UIImage(named: name)?.cgImage,
               let texture = try? await TextureResource(image: cgImage, options: .init(semantic: .color, mipmapsMode: .allocateAndGenerateAll)) {
                material.color = .init(tint: .white, texture: .init(texture))
                return material
            }
            try? await Task.sleep(for: .seconds(0.5))
        }
        return nil
    }

    /// Works out where each pin sits on screen. Only when something changed. While the globe turns by itself
    /// that is at most 30 times a second, to keep the app snappy; while you move it, every frame.
    private func project(live: GlobeCamera, distance: Float, now: Date, globe: Entity,
                         projector: RealityViewCameraContent) {
        if let last = motion.lastProjected, !motion.needsProjection,
           last.camera == live, last.size == motion.size {
            motion.projectionIsLate = false
            return
        }
        if let last = motion.lastProjected, !motion.needsProjection, !motion.isTouched, motion.flight == nil,
           now.timeIntervalSince(last.time) < 1.0 / 30 {
            motion.projectionIsLate = true      // catch up on a later frame, even if the globe stops now
            return
        }
        motion.projectionIsLate = false

        let cameraPosition = SIMD3<Float>(0, 0, distance)
        var result: [UUID: GlobeMotion.ProjectedPin] = [:]
        for target in motion.targets {
            let world = globe.convert(position: target.point, to: nil)
            // How much the spot faces the camera: above 0 means it's on the visible side.
            let normal = simd_normalize(world)
            let toCamera = simd_normalize(cameraPosition - world)
            let facing = Double(simd_dot(normal, toCamera))
            guard facing > 0.02,
                  let point = projector.project(point: world, to: .local),
                  point != .zero      // "top left corner" is what RealityKit answers before it is ready
            else { continue }
            result[target.id] = .init(point: point, facing: min(1, facing * 2.5))
        }
        // Only hand SwiftUI new positions when they really changed (saves redraws).
        if motion.projected != result { motion.projected = result }
        motion.lastProjected = (live, motion.size, now)
        // Right after launch RealityKit may not be ready to answer yet: keep trying until it is.
        // Retry a few times if nothing could be placed (RealityKit may not be ready right at launch),
        // but not forever: with every pin on the far side of the globe, empty is the right answer.
        if result.isEmpty && !motion.targets.isEmpty { motion.emptyRetries += 1 } else { motion.emptyRetries = 0 }
        motion.needsProjection = motion.size == .zero || (result.isEmpty && !motion.targets.isEmpty && motion.emptyRetries < 120)
    }
}

extension GlobeMath {
    /// RealityKit's sphere starts its texture at a different longitude than our maths.
    /// This turn (checked with test dots on Pekanbaru, Singapore and Jakarta) lines them up.
    static let textureYawOffset: Double = .pi / 2
}
