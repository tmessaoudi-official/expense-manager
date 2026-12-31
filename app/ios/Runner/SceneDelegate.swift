import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  private let cover = UIView()

  // No amount in the task switcher, whatever the settings (docs/spec/06-architecture.md §6.4).
  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    guard let window = self.window else { return }
    cover.frame = window.bounds
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    cover.backgroundColor = .systemBackground
    window.addSubview(cover)
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    cover.removeFromSuperview()
    super.sceneDidBecomeActive(scene)
  }
}
