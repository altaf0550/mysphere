import Flutter
import UIKit
import FirebaseAuth
import FirebaseCore

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    openURLContexts URLContexts: Set<UIOpenURLContext>
  ) {
    var remaining = Set<UIOpenURLContext>()
    for context in URLContexts {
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
