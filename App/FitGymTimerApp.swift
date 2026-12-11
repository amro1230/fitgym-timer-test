import SwiftUI

@main
struct FitGymTimerApp: App {
    @StateObject private var rest = RestTimer()
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(rest).preferredColorScheme(.dark)
        }
    }
}
