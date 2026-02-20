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
    
    // Larger base radii for more visual presence
    static let heavyRadius: CGFloat = 24
    static let lightRadius: CGFloat = 20
    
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
    
    private var baseRadius: CGFloat {
        marbleType == .heavy ? Self.heavyRadius : Self.lightRadius
    }
    
    private func setupAppearance() {
        let variance = baseRadius * 0.1
        let radius = baseRadius + CGFloat.random(in: -variance...variance)
        
        zPosition = 10
        
        switch marbleType {
        case .heavy:
            let palettes: [(UIColor, UIColor)] = [
                (UIColor(red: 0.35, green: 0.25, blue: 0.45, alpha: 1.0),
                 UIColor(red: 0.40, green: 0.30, blue: 0.50, alpha: 1.0)),
                (UIColor(red: 0.25, green: 0.35, blue: 0.50, alpha: 1.0),
                 UIColor(red: 0.30, green: 0.40, blue: 0.55, alpha: 1.0)),
                (UIColor(red: 0.45, green: 0.25, blue: 0.40, alpha: 1.0),
                 UIColor(red: 0.50, green: 0.30, blue: 0.45, alpha: 1.0))
            ]
            let colors = palettes.randomElement()!
            
            let circle = SKShapeNode(circleOfRadius: radius)
            circle.fillColor = colors.0
            circle.strokeColor = colors.1.withAlphaComponent(0.8)
            circle.lineWidth = 1.2
            self.path = circle.path
            self.fillColor = circle.fillColor
            self.strokeColor = circle.strokeColor
            self.lineWidth = circle.lineWidth
            
            // Specular highlight
            let hl = SKShapeNode(circleOfRadius: radius * 0.38)
            hl.fillColor = UIColor.white.withAlphaComponent(0.28)
            hl.strokeColor = .clear
            hl.position = CGPoint(x: -radius * 0.3, y: radius * 0.3)
            hl.zPosition = 1
            addChild(hl)
            
            // Secondary rim highlight
            let rim = SKShapeNode(circleOfRadius: radius * 0.2)
            rim.fillColor = UIColor.white.withAlphaComponent(0.12)
            rim.strokeColor = .clear
            rim.position = CGPoint(x: radius * 0.15, y: -radius * 0.25)
            rim.zPosition = 1
            addChild(rim)
            
            // Drop shadow
            let shadow = SKShapeNode(circleOfRadius: radius * 0.92)
            shadow.fillColor = UIColor.black.withAlphaComponent(0.14)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: 2.5, y: -2.5)
            shadow.zPosition = -1
            addChild(shadow)
            
        case .light:
            let pastels: [UIColor] = [
                UIColor(red: 1.0, green: 0.92, blue: 0.75, alpha: 0.95),
                UIColor(red: 0.82, green: 0.95, blue: 1.0, alpha: 0.95),
                UIColor(red: 0.95, green: 0.87, blue: 1.0, alpha: 0.95),
                UIColor(red: 0.87, green: 1.0, blue: 0.92, alpha: 0.95)
            ]
            let color = pastels.randomElement()!
            
            let circle = SKShapeNode(circleOfRadius: radius)
            circle.fillColor = color
            circle.strokeColor = UIColor.white.withAlphaComponent(0.9)
            circle.lineWidth = 1.5
            self.path = circle.path
            self.fillColor = circle.fillColor
            self.strokeColor = circle.strokeColor
            self.lineWidth = circle.lineWidth
            
            // Outer glow
            let glow = SKShapeNode(circleOfRadius: radius + 4)
            glow.fillColor = color.withAlphaComponent(0.35)
            glow.strokeColor = .clear
            glow.zPosition = -1
            addChild(glow)
            glowNode = glow
            
            let pulse = SKAction.sequence([
                SKAction.fadeAlpha(to: 0.5, duration: 1.4),
                SKAction.fadeAlpha(to: 0.35, duration: 1.4)
            ])
            glow.run(SKAction.repeatForever(pulse))
            
            // Specular highlight
            let hl = SKShapeNode(circleOfRadius: radius * 0.42)
            hl.fillColor = UIColor.white.withAlphaComponent(0.5)
            hl.strokeColor = .clear
            hl.position = CGPoint(x: -radius * 0.28, y: radius * 0.28)
            hl.zPosition = 1
            addChild(hl)
            
            // Drop shadow
            let shadow = SKShapeNode(circleOfRadius: radius * 0.88)
            shadow.fillColor = UIColor.black.withAlphaComponent(0.07)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: 2, y: -2)
            shadow.zPosition = -2
            addChild(shadow)
        }
    }
    
    private func setupPhysics() {
        let variance = baseRadius * 0.08
        let radius = baseRadius + CGFloat.random(in: -variance...variance)
        
        physicsBody = SKPhysicsBody(circleOfRadius: radius)
        physicsBody?.isDynamic = true
        physicsBody?.affectedByGravity = true
        physicsBody?.allowsRotation = true
        physicsBody?.usesPreciseCollisionDetection = true
        
        switch marbleType {
        case .heavy:
            physicsBody?.mass = 5.0
            physicsBody?.restitution = 0.12
            physicsBody?.friction = 0.95
            physicsBody?.linearDamping = 0.75
            physicsBody?.angularDamping = 0.88
        case .light:
            physicsBody?.mass = 1.2
            physicsBody?.restitution = 0.16
            physicsBody?.friction = 0.92
            physicsBody?.linearDamping = 0.72
            physicsBody?.angularDamping = 0.86
        }
        
        physicsBody?.categoryBitMask = 1
        physicsBody?.contactTestBitMask = 1 | 2
        physicsBody?.collisionBitMask = 1 | 2
    }
    
    private func addInitialRotation() {
        zRotation = CGFloat.random(in: 0...(2 * .pi))
        physicsBody?.angularVelocity = CGFloat.random(in: -0.4...0.4)
    }
}
