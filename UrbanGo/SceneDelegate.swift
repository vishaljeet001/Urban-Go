import UIKit
import FirebaseAuth

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = (scene as? UIWindowScene) else { return }
        window = UIWindow(windowScene: scene)
        
        // Check if user is logged in
        if Auth.auth().currentUser == nil {
            let nav = UINavigationController(rootViewController: LoginController())
            window?.rootViewController = nav
        } else {
            let nav = UINavigationController(rootViewController: HomeController())
            window?.rootViewController = nav
        }
        
        window?.makeKeyAndVisible()
    }
}
