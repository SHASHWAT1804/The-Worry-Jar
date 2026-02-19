import SpriteKit

/// Realistic jar scene with proper marble containment and stacking
class JarScene: SKScene, @MainActor SKPhysicsContactDelegate {
    
    private var jarContainer: SKShapeNode?
    private var jarFillIndicator: SKShapeNode?
    private var innerGlow: SKShapeNode?
    private var marbles: [MarbleNode] = []
    private var lastContactTime: TimeInterval = 0
    private var isInitialSetup = true
    
    // Jar capacity limit - increased for better visual filling
    private let maxMarbles = 50
    
    // Jar dimensions (stored for physics calculations)
    private var jarWidth: CGFloat = 0
    private var jarHeight: CGFloat = 0
    private var jarX: CGFloat = 0
    private var jarY: CGFloat = 0
    
    override func didMove(to view: SKView) {
        if size.width == 0 || size.height == 0 {
            size = view.bounds.size
        }
        
        setupScene()
        setupJar()
        
        // Delay marble restoration to prevent initial vibration
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.isInitialSetup = false
            self?.restoreMarbles()
        }
    }
    
    private func setupScene() {
        // Transparent background to show SwiftUI background
        backgroundColor = .clear
        
        // Stronger gravity for better stacking
        physicsWorld.gravity = CGVector(dx: 0, dy: -18.0)
        physicsWorld.contactDelegate = self
        physicsWorld.speed = 1.0
    }
    
    private func setupJar() {
        guard size.width > 0 && size.height > 0 else { return }
        
        // Store jar dimensions - moved higher for better visibility
        jarWidth = size.width * 0.72
        jarHeight = size.height * 0.50
        jarX = size.width / 2
        jarY = size.height * 0.25
        
        let jarPath = createRealisticJarPath(width: jarWidth, height: jarHeight)
        
        let jar = SKShapeNode(path: jarPath)
        jar.position = CGPoint(x: jarX, y: jarY)
        jar.zPosition = 5  // Behind marbles but in front of background
        
        // Enhanced adaptive colors for dark mode
        if #available(iOS 13.0, *) {
            jar.strokeColor = UIColor.label.withAlphaComponent(0.18)
            jar.fillColor = UIColor.secondarySystemBackground.withAlphaComponent(0.35)
        } else {
            jar.strokeColor = UIColor(white: 0.82, alpha: 0.95)
            jar.fillColor = UIColor(white: 1.0, alpha: 0.15)
        }
        jar.lineWidth = 5
        
        // Multiple inner highlights for depth
        let innerHighlightPath1 = createRealisticJarPath(width: jarWidth * 0.97, height: jarHeight * 0.98)
        let innerHighlight1 = SKShapeNode(path: innerHighlightPath1)
        innerHighlight1.strokeColor = UIColor.white.withAlphaComponent(0.35)
        innerHighlight1.lineWidth = 2.5
        innerHighlight1.position = CGPoint(x: -3, y: 3)
        jar.addChild(innerHighlight1)
        
        let innerHighlightPath2 = createRealisticJarPath(width: jarWidth * 0.94, height: jarHeight * 0.96)
        let innerHighlight2 = SKShapeNode(path: innerHighlightPath2)
        innerHighlight2.strokeColor = UIColor.white.withAlphaComponent(0.15)
        innerHighlight2.lineWidth = 1.5
        innerHighlight2.position = CGPoint(x: -5, y: 5)
        jar.addChild(innerHighlight2)
        
        // Outer reflection with gradient effect
        let outerReflectionPath = createRealisticJarPath(width: jarWidth, height: jarHeight)
        let outerReflection = SKShapeNode(path: outerReflectionPath)
        outerReflection.strokeColor = UIColor.white.withAlphaComponent(0.5)
        outerReflection.lineWidth = 2
        outerReflection.position = CGPoint(x: 3, y: 4)
        jar.addChild(outerReflection)
        
        // Inner glow with better visibility
        let glowPath = createJarFillPath(width: jarWidth, height: jarHeight)
        let glow = SKShapeNode(path: glowPath)
        glow.fillColor = UIColor.cyan.withAlphaComponent(0.06)
        glow.strokeColor = .clear
        glow.zPosition = -1
        jar.addChild(glow)
        innerGlow = glow
        
        // Enhanced shadow with gradient
        let shadowPath = UIBezierPath(ovalIn: CGRect(
            x: -jarWidth/2 + 30,
            y: -20,
            width: jarWidth - 60,
            height: 28
        ))
        let shadow = SKShapeNode(path: shadowPath.cgPath)
        shadow.fillColor = UIColor.black.withAlphaComponent(0.12)
        shadow.strokeColor = .clear
        shadow.zPosition = -3
        
        // Add blur effect to shadow
        let shadowBlur = SKShapeNode(path: shadowPath.cgPath)
        shadowBlur.fillColor = UIColor.black.withAlphaComponent(0.05)
        shadowBlur.strokeColor = .clear
        shadowBlur.zPosition = -4
        shadowBlur.setScale(1.1)
        jar.addChild(shadowBlur)
        jar.addChild(shadow)
        
        addChild(jar)
        jarContainer = jar
        
        // Create comprehensive physics boundaries
        createJarPhysicsBoundaries()
    }
    
    private func createJarPhysicsBoundaries() {
        guard let jar = jarContainer else { return }
        
        let neckWidth = jarWidth * 0.65
        let neckHeight = jarHeight * 0.12
        let bodyHeight = jarHeight - neckHeight
        
        // Bottom wall (solid)
        let bottomPath = UIBezierPath()
        bottomPath.move(to: CGPoint(x: -jarWidth/2 + 5, y: 0))
        bottomPath.addLine(to: CGPoint(x: jarWidth/2 - 5, y: 0))
        
        let bottomBody = SKPhysicsBody(edgeFrom: CGPoint(x: -jarWidth/2 + 5, y: 0), to: CGPoint(x: jarWidth/2 - 5, y: 0))
        bottomBody.categoryBitMask = 2
        bottomBody.friction = 0.95
        bottomBody.restitution = 0.1
        
        let bottomNode = SKNode()
        bottomNode.physicsBody = bottomBody
        jar.addChild(bottomNode)
        
        // Right wall (with segments for better containment)
        let rightSegments = 10
        for i in 0..<rightSegments {
            let startY = CGFloat(i) * (bodyHeight / CGFloat(rightSegments))
            let endY = CGFloat(i + 1) * (bodyHeight / CGFloat(rightSegments))
            let startX = jarWidth/2 - CGFloat(i) * 2
            let endX = jarWidth/2 - CGFloat(i + 1) * 2
            
            let rightBody = SKPhysicsBody(edgeFrom: CGPoint(x: startX, y: startY), to: CGPoint(x: endX, y: endY))
            rightBody.categoryBitMask = 2
            rightBody.friction = 0.95
            rightBody.restitution = 0.1
            
            let rightNode = SKNode()
            rightNode.physicsBody = rightBody
            jar.addChild(rightNode)
        }
        
        // Right neck
        let rightNeckBody = SKPhysicsBody(edgeFrom: CGPoint(x: jarWidth/2 - 20, y: bodyHeight), to: CGPoint(x: neckWidth/2, y: jarHeight))
        rightNeckBody.categoryBitMask = 2
        rightNeckBody.friction = 0.95
        rightNeckBody.restitution = 0.1
        
        let rightNeckNode = SKNode()
        rightNeckNode.physicsBody = rightNeckBody
        jar.addChild(rightNeckNode)
        
        // Left wall (with segments for better containment)
        let leftSegments = 10
        for i in 0..<leftSegments {
            let startY = CGFloat(i) * (bodyHeight / CGFloat(leftSegments))
            let endY = CGFloat(i + 1) * (bodyHeight / CGFloat(leftSegments))
            let startX = -jarWidth/2 + CGFloat(i) * 2
            let endX = -jarWidth/2 + CGFloat(i + 1) * 2
            
            let leftBody = SKPhysicsBody(edgeFrom: CGPoint(x: startX, y: startY), to: CGPoint(x: endX, y: endY))
            leftBody.categoryBitMask = 2
            leftBody.friction = 0.95
            leftBody.restitution = 0.1
            
            let leftNode = SKNode()
            leftNode.physicsBody = leftBody
            jar.addChild(leftNode)
        }
        
        // Left neck
        let leftNeckBody = SKPhysicsBody(edgeFrom: CGPoint(x: -jarWidth/2 + 20, y: bodyHeight), to: CGPoint(x: -neckWidth/2, y: jarHeight))
        leftNeckBody.categoryBitMask = 2
        leftNeckBody.friction = 0.95
        leftNeckBody.restitution = 0.1
        
        let leftNeckNode = SKNode()
        leftNeckNode.physicsBody = leftNeckBody
        jar.addChild(leftNeckNode)
    }
    
    private func createRealisticJarPath(width: CGFloat, height: CGFloat) -> CGPath {
        let path = UIBezierPath()
        
        let neckWidth = width * 0.65
        let neckHeight = height * 0.12
        let bodyHeight = height - neckHeight
        let bottomRadius: CGFloat = 25
        
        // Bottom left
        path.move(to: CGPoint(x: -width/2 + bottomRadius, y: 0))
        path.addArc(
            withCenter: CGPoint(x: -width/2 + bottomRadius, y: bottomRadius),
            radius: bottomRadius,
            startAngle: .pi,
            endAngle: .pi * 1.5,
            clockwise: true
        )
        
        // Bottom
        path.addLine(to: CGPoint(x: width/2 - bottomRadius, y: 0))
        
        // Bottom right
        path.addArc(
            withCenter: CGPoint(x: width/2 - bottomRadius, y: bottomRadius),
            radius: bottomRadius,
            startAngle: .pi * 1.5,
            endAngle: 0,
            clockwise: true
        )
        
        // Right side
        path.addCurve(
            to: CGPoint(x: width/2, y: bodyHeight),
            controlPoint1: CGPoint(x: width/2, y: bodyHeight * 0.35),
            controlPoint2: CGPoint(x: width/2 + 8, y: bodyHeight * 0.65)
        )
        
        // Neck right
        path.addCurve(
            to: CGPoint(x: neckWidth/2, y: height),
            controlPoint1: CGPoint(x: width/2, y: bodyHeight + neckHeight * 0.35),
            controlPoint2: CGPoint(x: neckWidth/2 + 12, y: bodyHeight + neckHeight * 0.75)
        )
        
        // Rim
        path.addLine(to: CGPoint(x: neckWidth/2 + 5, y: height))
        path.addLine(to: CGPoint(x: neckWidth/2 + 5, y: height + 3))
        path.addLine(to: CGPoint(x: -neckWidth/2 - 5, y: height + 3))
        path.addLine(to: CGPoint(x: -neckWidth/2 - 5, y: height))
        path.addLine(to: CGPoint(x: -neckWidth/2, y: height))
        
        // Neck left
        path.addCurve(
            to: CGPoint(x: -width/2, y: bodyHeight),
            controlPoint1: CGPoint(x: -neckWidth/2 - 12, y: bodyHeight + neckHeight * 0.75),
            controlPoint2: CGPoint(x: -width/2, y: bodyHeight + neckHeight * 0.35)
        )
        
        // Left side
        path.addCurve(
            to: CGPoint(x: -width/2, y: bottomRadius),
            controlPoint1: CGPoint(x: -width/2 - 8, y: bodyHeight * 0.65),
            controlPoint2: CGPoint(x: -width/2, y: bodyHeight * 0.35)
        )
        
        path.close()
        return path.cgPath
    }
    
    private func createJarFillPath(width: CGFloat, height: CGFloat) -> CGPath {
        let path = UIBezierPath()
        let bottomRadius: CGFloat = 23
        
        path.move(to: CGPoint(x: -width/2 + bottomRadius, y: 2))
        path.addLine(to: CGPoint(x: width/2 - bottomRadius, y: 2))
        path.addArc(
            withCenter: CGPoint(x: width/2 - bottomRadius, y: bottomRadius),
            radius: bottomRadius - 2,
            startAngle: .pi * 1.5,
            endAngle: 0,
            clockwise: true
        )
        path.addLine(to: CGPoint(x: width/2 - 2, y: height * 0.88))
        path.addLine(to: CGPoint(x: -width/2 + 2, y: height * 0.88))
        path.addLine(to: CGPoint(x: -width/2 + 2, y: bottomRadius))
        path.addArc(
            withCenter: CGPoint(x: -width/2 + bottomRadius, y: bottomRadius),
            radius: bottomRadius - 2,
            startAngle: .pi,
            endAngle: .pi * 1.5,
            clockwise: true
        )
        path.close()
        
        return path.cgPath
    }
    
    /// Check if jar is full
    func isJarFull() -> Bool {
        return marbles.count >= maxMarbles
    }
    
    /// Get current marble count
    func currentMarbleCount() -> Int {
        return marbles.count
    }
    
    /// Get max capacity
    func maxCapacity() -> Int {
        return maxMarbles
    }
    
    func spawnMarble(type: MarbleType, emotionName: String) {
        guard let jar = jarContainer else {
            return
        }
        
        // Check if jar is full
        guard !isJarFull() else {
            return
        }
        
        let marble = MarbleNode(type: type)
        
        // Spawn from center of neck with small variation
        let neckWidth = jarWidth * 0.65
        let spawnRange = neckWidth * 0.3  // Narrower spawn for better stacking
        let randomX = CGFloat.random(in: -spawnRange/2...spawnRange/2)
        
        // Calculate absolute spawn position (jar is now higher, so adjust spawn accordingly)
        let spawnX = jarX + randomX
        let spawnY = jarY + jarHeight + 100  // Spawn well above the jar opening
        
        marble.position = CGPoint(x: spawnX, y: spawnY)
        
        addChild(marble)
        marbles.append(marble)
        
        updateInnerGlow()
        
        // Don't trigger haptics here - they'll trigger on collision
        // This prevents double-haptics
    }
    
    private func updateInnerGlow() {
        guard let glow = innerGlow else { return }
        
        let todayEntries = MoodStore.shared.getTodayEntries()
        guard !todayEntries.isEmpty else {
            glow.fillColor = UIColor.cyan.withAlphaComponent(0.05)
            return
        }
        
        let marbleCount = todayEntries.count
        let glowIntensity = min(0.05 + Double(marbleCount) * 0.008, 0.18)
        
        let heavyRatio = MoodStore.shared.heavyPercentage(for: todayEntries)
        
        let color: UIColor
        if heavyRatio > 0.6 {
            color = UIColor(red: 0.5, green: 0.3, blue: 0.6, alpha: glowIntensity)
        } else if heavyRatio < 0.4 {
            color = UIColor(red: 0.6, green: 0.9, blue: 1.0, alpha: glowIntensity)
        } else {
            color = UIColor(red: 0.7, green: 0.8, blue: 0.9, alpha: glowIntensity)
        }
        
        glow.run(SKAction.colorize(with: color, colorBlendFactor: 1.0, duration: 0.4))
    }
    
    func emptyJar() {
        guard !marbles.isEmpty else { return }
        
        // Set initial setup flag to prevent haptics during clear
        isInitialSetup = true
        
        for marble in marbles {
            for _ in 0..<15 {
                let particle = SKShapeNode(circleOfRadius: 2.5)
                particle.fillColor = marble.fillColor
                particle.strokeColor = .clear
                particle.position = marble.position
                particle.alpha = 0.8
                
                let angle = CGFloat.random(in: 0...(2 * .pi))
                let speed = CGFloat.random(in: 40...120)
                let dx = cos(angle) * speed
                let dy = sin(angle) * speed
                
                addChild(particle)
                
                particle.run(SKAction.sequence([
                    SKAction.group([
                        SKAction.move(by: CGVector(dx: dx, dy: dy), duration: 0.7),
                        SKAction.fadeOut(withDuration: 0.7),
                        SKAction.scale(to: 0.1, duration: 0.7)
                    ]),
                    SKAction.removeFromParent()
                ]))
            }
            
            marble.run(SKAction.sequence([
                SKAction.group([
                    SKAction.fadeOut(withDuration: 0.4),
                    SKAction.scale(to: 0.1, duration: 0.4)
                ]),
                SKAction.removeFromParent()
            ]))
        }
        
        marbles.removeAll()
        
        jarContainer?.run(SKAction.sequence([
            SKAction.rotate(byAngle: 0.04, duration: 0.08),
            SKAction.rotate(byAngle: -0.08, duration: 0.08),
            SKAction.rotate(byAngle: 0.04, duration: 0.08)
        ]))
        
        // Play coordinated haptic + sound
        HapticManager.shared.playRelease()
        updateInnerGlow()
        
        // Re-enable haptics after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.isInitialSetup = false
        }
    }
    
    func clearJarVisually() {
        isInitialSetup = true
        
        for marble in marbles {
            marble.run(SKAction.sequence([
                SKAction.fadeOut(withDuration: 0.3),
                SKAction.removeFromParent()
            ]))
        }
        marbles.removeAll()
        updateInnerGlow()
        
        // Re-enable haptics after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            self?.isInitialSetup = false
        }
    }
    
    private func restoreMarbles() {
        guard jarContainer != nil else { return }
        
        let todayEntries = MoodStore.shared.getTodayEntries()
        let entriesToRestore = Array(todayEntries.prefix(maxMarbles))
        
        for entry in entriesToRestore {
            spawnMarble(type: entry.isHeavy ? .heavy : .light, emotionName: entry.emotionName)
        }
    }
    
    func didBegin(_ contact: SKPhysicsContact) {
        // Skip haptics during initial setup
        guard !isInitialSetup else { return }
        
        let currentTime = Date().timeIntervalSince1970
        guard currentTime - lastContactTime > 0.1 else { return }
        lastContactTime = currentTime
        
        let bodyA = contact.bodyA
        let bodyB = contact.bodyB
        
        let marbleA = bodyA.node as? MarbleNode
        let marbleB = bodyB.node as? MarbleNode
        
        let isJarCollision = (bodyA.categoryBitMask == 2 || bodyB.categoryBitMask == 2)
        
        guard contact.collisionImpulse > 1.0 else { return }
        
        if isJarCollision {
            if let marble = marbleA ?? marbleB {
                // Use new emotionally-aligned haptic system
                HapticManager.shared.playDrop(for: marble.marbleType)
                
                if marble.marbleType == .heavy && contact.collisionImpulse > 3.0 {
                    triggerJarShake(intensity: 0.012)
                }
            }
        } else if marbleA != nil && marbleB != nil {
            // Marble-to-marble collision - softer feedback
            if contact.collisionImpulse > 2.5 {
                let hasHeavy = marbleA?.marbleType == .heavy || marbleB?.marbleType == .heavy
                if hasHeavy {
                    HapticManager.shared.playDrop(for: .heavy)
                } else {
                    HapticManager.shared.playDrop(for: .light)
                }
            }
        }
    }
    
    private func triggerJarShake(intensity: CGFloat) {
        guard let jar = jarContainer else { return }
        
        jar.run(SKAction.sequence([
            SKAction.rotate(byAngle: intensity, duration: 0.04),
            SKAction.rotate(byAngle: -intensity * 2, duration: 0.04),
            SKAction.rotate(byAngle: intensity, duration: 0.04)
        ]))
    }
    
    override func update(_ currentTime: TimeInterval) {
        guard let jar = jarContainer else { return }
        
        // Remove marbles that somehow escaped the jar
        for marble in marbles {
            let marbleWorldPos = marble.position
            let jarWorldPos = jar.position
            
            // Check if marble is way outside jar bounds
            let relativeX = marbleWorldPos.x - jarWorldPos.x
            let relativeY = marbleWorldPos.y - jarWorldPos.y
            
            // Remove if too far outside or below jar
            if relativeY < -50 || abs(relativeX) > jarWidth/2 + 50 {
                marble.removeFromParent()
                if let index = marbles.firstIndex(of: marble) {
                    marbles.remove(at: index)
                }
            }
        }
    }
}
