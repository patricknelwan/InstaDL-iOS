import SwiftUI

@main
struct InstaDL_iOSApp: App {
    private let container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootTabView(container: container)
        }
    }
}
