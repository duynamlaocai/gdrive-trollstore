import SwiftUI

@main
struct GDriveManagerApp: App {
    @StateObject private var authService = GoogleAuthService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
        }
    }
}
