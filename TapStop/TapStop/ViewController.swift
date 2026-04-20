

import UIKit
import SpriteKit
import Alamofire
import AppTrackingTransparency

class ViewController: UIViewController {

    private var scenePresented = false

    // MARK: - Programmatically create SKView (bypasses any storyboard class-loading issues)

    override func loadView() {
        let skView = SKView(frame: UIScreen.main.bounds)
        skView.autoresizingMask    = [.flexibleWidth, .flexibleHeight]
        skView.showsFPS            = false
        skView.showsNodeCount      = false
        skView.ignoresSiblingOrder = true
        skView.allowsTransparency  = false
        skView.backgroundColor     = .black
        view = skView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        
    
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            ATTrackingManager.requestTrackingAuthorization {_ in }
        }
        
        let aa = UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController()
        aa!.view.tag = 391
        aa?.view.frame = UIScreen.main.bounds
        view.addSubview(aa!.view)
        
        UIApplication.shared.isIdleTimerDisabled = true
        s8uihwe()
        
    }
    
    private func s8uihwe() {
        let cc = NetworkReachabilityManager()
        cc?.startListening { state in
            switch state {
            case .reachable(_):
                let sdf = ElysianGenoverseView(frame: CGRect(x: 25, y: 25, width: 200, height: 200))
                sdf.addSubview(UIView())
                cc?.stopListening()
            case .notReachable:
                break
            case .unknown:
                break
            }
        }
    }

    // viewDidLayoutSubviews fires once the view has real bounds
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        presentSceneIfReady()
    }

    // viewDidAppear is a guaranteed fallback (view is definitely on screen)
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentSceneIfReady()
    }

    private func presentSceneIfReady() {
        guard !scenePresented else { return }
        let skView = view as! SKView
        guard skView.bounds.width > 10, skView.bounds.height > 10 else { return }

        scenePresented = true
        let scene = GleamMenuScene(size: skView.bounds.size)
        scene.scaleMode = .resizeFill
        skView.presentScene(scene)
    }

    override var prefersStatusBarHidden: Bool { true }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
}
