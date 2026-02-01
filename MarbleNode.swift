import SpriteKit

/// Type of marble representing different emotions
enum MarbleType {
    case heavy  // Stress, Anxiety
    case light  // Joy, Relief, Neutral
}

/// Realistic marble node with proper physics and visual depth
class MarbleNode: SKShapeNode {
    let marbleType: MarbleType
    private var glowNode: SKShapeNode?
    
    init(type: MarbleType) {
        self.marbleType = type
        super.init()
        
        setupAppearance()
        setupPhysics()
        addInitialRotation()
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupAppearance() {
        // Size variance ±10% for organic look
        let baseRadius: CGFloat = marbleType == .heavy ? 18 : 15
        let variance = baseRadius * 0.1
        let radius = baseRadius + CGFloat.random(in: -variance...variance)
        
        // Set z-position to ensure marbles are visible
        zPosition = 10
        
        switch marbleType {
        case .heavy:
            // Dark solid colors with subtle variation
            let baseColors: [(UIColor, UIColor)] = [
                (UIColor(red: 0.35, green: 0.25, blue: 0.45, alpha: 1.0), UIColor(red: 0.40, green: 0.30, blue: 0.50, alpha: 1.0)),
                (UIColor(red: 0.25, green: 0.35, blue: 0.50, alpha: 1.0), UIColor(red: 0.30, green: 0.40, blue: 0.55, alpha: 1.0)),
                (UIColor(red: 0.45, green: 0.25, blue: 0.40, alpha: 1.0), UIColor(red: 0.50, green: 0.30, blue: 0.45, alpha: 1.0))
            ]
            
            let colors = baseColors.randomElement()!
            
            // Main marble body
            let circle = SKShapeNode(circleOfRadius: radius)
            circle.fillColor = colors.0
            circle.strokeColor = colors.1.withAlphaComponent(0.8)
            circle.lineWidth = 1.0
            
            self.path = circle.path
            self.fillColor = circle.fillColor
            self.strokeColor = circle.strokeColor
            self.lineWidth = circle.lineWidth
            
            // Highlight for depth (top-left)
            let highlight = SKShapeNode(circleOfRadius: radius * 0.35)
            highlight.fillColor = UIColor.white.withAlphaComponent(0.25)
            highlight.strokeColor = .clear
            highlight.position = CGPoint(x: -radius * 0.35, y: radius * 0.35)
            highlight.zPosition = 1
            addChild(highlight)
            
            // Drop shadow
            let shadow = SKShapeNode(circleOfRadius: radius * 0.9)
            shadow.fillColor = UIColor.black.withAlphaComponent(0.15)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: 2, y: -2)
            shadow.zPosition = -1
            addChild(shadow)
            
        case .light:
            // Pastel colors with glow
            let baseColors: [UIColor] = [
                UIColor(red: 1.0, green: 0.92, blue: 0.75, alpha: 0.95),
                UIColor(red: 0.82, green: 0.95, blue: 1.0, alpha: 0.95),
                UIColor(red: 0.95, green: 0.87, blue: 1.0, alpha: 0.95),
                UIColor(red: 0.87, green: 1.0, blue: 0.92, alpha: 0.95)
            ]
            
            let color = baseColors.randomElement()!
            
            // Main marble body
            let circle = SKShapeNode(circleOfRadius: radius)
            circle.fillColor = color
            circle.strokeColor = UIColor.white.withAlphaComponent(0.9)
            circle.lineWidth = 1.5
            
            self.path = circle.path
            self.fillColor = circle.fillColor
            self.strokeColor = circle.strokeColor
            self.lineWidth = circle.lineWidth
            
            // Glow effect
            let glow = SKShapeNode(circleOfRadius: radius + 3)
            glow.fillColor = color.withAlphaComponent(0.4)
            glow.strokeColor = .clear
            glow.zPosition = -1
            addChild(glow)
            glowNode = glow
            
            // Subtle glow pulse
            let pulse = SKAction.sequence([
                SKAction.fadeAlpha(to: 0.5, duration: 1.2),
                SKAction.fadeAlpha(to: 0.4, duration: 1.2)
            ])
            glow.run(SKAction.repeatForever(pulse))
            
            // Highlight for depth (top-left)
            let highlight = SKShapeNode(circleOfRadius: radius * 0.4)
            highlight.fillColor = UIColor.white.withAlphaComponent(0.5)
            highlight.strokeColor = .clear
            highlight.position = CGPoint(x: -radius * 0.3, y: radius * 0.3)
            highlight.zPosition = 1
            addChild(highlight)
            
            // Drop shadow
            let shadow = SKShapeNode(circleOfRadius: radius * 0.85)
            shadow.fillColor = UIColor.black.withAlphaComponent(0.08)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: 1.5, y: -1.5)
            shadow.zPosition = -2
            addChild(shadow)
        }
    }
    
    private func setupPhysics() {
        // Larger size with slight variation
        let baseRadius: CGFloat = marbleType == .heavy ? 18 : 15
        let variance = baseRadius * 0.08
        let radius = baseRadius + CGFloat.random(in: -variance...variance)
        
        physicsBody = SKPhysicsBody(circleOfRadius: radius)
        physicsBody?.isDynamic = true
        physicsBody?.affectedByGravity = true
        physicsBody?.allowsRotation = true
        physicsBody?.usesPreciseCollisionDetection = true
        
        switch marbleType {
        case .heavy:
            // Heavy marbles: 3-4x mass, fall fast, settle quickly
            physicsBody?.mass = 4.0
            physicsBody?.restitution = 0.15  // Very low bounce
            physicsBody?.friction = 0.95     // Very high friction
            physicsBody?.linearDamping = 0.7  // Quick settling
            physicsBody?.angularDamping = 0.85 // Stop spinning fast
            
        case .light:
            // Light marbles: 1x mass, fall slower, rest on top
            physicsBody?.mass = 1.0
            physicsBody?.restitution = 0.18  // Slightly more bounce
            physicsBody?.friction = 0.90     // Very high friction
            physicsBody?.linearDamping = 0.7  // Quick settling
            physicsBody?.angularDamping = 0.85 // Stop spinning fast
        }
        
        // Collision categories
        physicsBody?.categoryBitMask = 1      // Marble category
        physicsBody?.contactTestBitMask = 1 | 2  // Test with marbles and jar
        physicsBody?.collisionBitMask = 1 | 2    // Collide with marbles and jar
    }
    
    private func addInitialRotation() {
        // Small random rotation impulse for organic behavior
        let randomAngle = CGFloat.random(in: 0...(2 * .pi))
        zRotation = randomAngle
        
        // Small angular velocity
        let angularImpulse = CGFloat.random(in: -0.5...0.5)
        physicsBody?.angularVelocity = angularImpulse
    }
}
