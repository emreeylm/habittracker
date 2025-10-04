import SwiftUI
import CoreData

@main
struct HabitTrackerApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .task {
                    // Bildirim izni (varsa)
                    NotificationManager.shared.requestAuthorization()
                    // Uygulama ilk açıldığında gün değişmişse reset yap
                    ResetManager.shared.resetIfNeeded(context: persistenceController.container.viewContext)
                }
                // iOS16/17 uyumlu: aktif olunca (foreground) reset kontrolü
                .onBecomeActive {
                    ResetManager.shared.resetIfNeeded(context: persistenceController.container.viewContext)
                }
        }
    }
}

// MARK: - iOS16/17 uyumlu scenePhase değişimini dinleme

private struct ScenePhaseObserver: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    let onActive: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            // iOS 17+: iki parametreli closure kullan
            content.onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active { onActive() }
            }
        } else {
            // iOS 16: eski (tek parametreli) sürüm
            content.onChange(of: scenePhase) { newPhase in
                if newPhase == .active { onActive() }
            }
        }
    }
}

private extension View {
    func onBecomeActive(perform action: @escaping () -> Void) -> some View {
        self.modifier(ScenePhaseObserver(onActive: action))
    }
}
