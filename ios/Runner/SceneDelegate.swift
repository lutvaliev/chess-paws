import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  // Before the system takes the picture for the app switcher.
  override func sceneDidEnterBackground(_ scene: UIScene) {
    super.sceneDidEnterBackground(scene)
    ScreenCover.shared.show(in: window)
  }

  override func sceneWillEnterForeground(_ scene: UIScene) {
    super.sceneWillEnterForeground(scene)
    ScreenCover.shared.hideLater()
  }
}

/// A plain cream view over the whole app while it is in the background, so
/// the app switcher never shows the parent zone or the nickname (D-027).
/// Flutter (`AppCover` in Dart) takes it away once it has drawn a new frame.
final class ScreenCover {
  static let shared = ScreenCover()

  private var view: UIView?
  private var channel: FlutterMethodChannel?
  private var shown = 0

  func listen(on messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "chess_paws/cover", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "uncover" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.hide()
      result(nil)
    }
    self.channel = channel
  }

  func show(in window: UIWindow?) {
    shown += 1
    guard view == nil, let window = window else { return }
    let cover = UIView(frame: window.bounds)
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    // ForestPalette.cream
    cover.backgroundColor = UIColor(
      red: 255 / 255, green: 251 / 255, blue: 242 / 255, alpha: 1)
    window.addSubview(cover)
    view = cover
  }

  /// If Flutter says nothing, the app must not stay covered.
  func hideLater() {
    let current = shown
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
      guard let self = self, self.shown == current else { return }
      self.hide()
    }
  }

  private func hide() {
    // A late message from before the app was left again.
    if view?.window?.windowScene?.activationState == .background { return }
    view?.removeFromSuperview()
    view = nil
  }
}
