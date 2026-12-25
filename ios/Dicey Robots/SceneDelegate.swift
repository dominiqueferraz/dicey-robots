import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  // The folded Duo presents a phone-sized screen, even in landscape.
  private static let isDuo: Bool = {
    #if targetEnvironment(simulator)
      return ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] == "iPhone19,4"
    #else
      var system = utsname()
      uname(&system)
      return withUnsafeBytes(of: system.machine) { bytes in
        String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self) == "iPhone19,4"
      }
    #endif
  }()

  @available(iOS 27.0, *)
  override func supportedInterfaceOrientations(for windowScene: UIWindowScene) -> UIInterfaceOrientationMask {
    if windowScene.traitCollection.userInterfaceIdiom == .pad { return .all }
    let size = windowScene.screen.bounds.size
    return Self.isDuo || min(size.width, size.height) >= 600 ? .allButUpsideDown : .portrait
  }
}
