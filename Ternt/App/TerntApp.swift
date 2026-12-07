import GooglePlacesSwift
import GoogleSignIn
import SwiftUI
import UIKit

@main
struct TerntApp: App {
    init() {
        let caret = UIColor(white: 0.96, alpha: 1)
        UITextField.appearance().tintColor = caret
        UITextView.appearance().tintColor = caret
        InterFont.register()
        let key = Bundle.main.object(forInfoDictionaryKey: "PlacesAPIKey") as? String ?? ""
        if !key.isEmpty {
            _ = PlacesClient.provideAPIKey(key)
        }
    }
    @State private var app = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .preferredColorScheme(.dark)
                .onAppear { app.applyInterfaceStyle() }
                .onChange(of: app.theme) { _, _ in app.applyInterfaceStyle() }
                .onOpenURL { GIDSignIn.sharedInstance.handle($0) }
        }
    }
}
