import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    if let url = connectionOptions.urlContexts.first?.url {
      KovaNativeBridge.shared.handleIncomingUrl(url)
    }
    if let shortcut = connectionOptions.shortcutItem {
      KovaNativeBridge.shared.handleQuickAction(shortcut.type)
    }
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    if let url = URLContexts.first?.url {
      KovaNativeBridge.shared.handleIncomingUrl(url)
    }
    super.scene(scene, openURLContexts: URLContexts)
  }

  override func windowScene(
    _ windowScene: UIWindowScene,
    performActionFor shortcutItem: UIApplicationShortcutItem,
    completionHandler: @escaping (Bool) -> Void
  ) {
    KovaNativeBridge.shared.handleQuickAction(shortcutItem.type)
    super.windowScene(
      windowScene,
      performActionFor: shortcutItem,
      completionHandler: completionHandler
    )
  }
}
