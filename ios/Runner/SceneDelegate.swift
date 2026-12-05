import Flutter
import UIKit
import FirebaseAuth
import FirebaseCore
import GoogleSignIn

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    openURLContexts URLContexts: Set<UIOpenURLContext>
  ) {
    var remaining = Set<UIOpenURLContext>()
    for context in URLContexts {
      // Google's redirect is /oauth2callback on the reversed client id.
      // Resume it before Auth.canHandle, which consumes a phone-auth URL
      // (firebaseauth/link) and would otherwise drop the Google callback.
      if GIDSignIn.sharedInstance.handle(context.url) {
        continue
      }
      if FirebaseApp.app() != nil, Auth.auth().canHandle(context.url) {
        continue
      }
      remaining.insert(context)
    }
    if !remaining.isEmpty {
      super.scene(scene, openURLContexts: remaining)
    }
  }
}
