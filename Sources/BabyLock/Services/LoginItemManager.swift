import Foundation
import ServiceManagement
import os

/// Manages macOS Launch at Login registration using the modern `SMAppService.mainApp` API.
@MainActor
final class LoginItemManager {
    private let logger = Logger(subsystem: "com.nithesh.babylock", category: "LoginItemManager")

    var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    var requiresApproval: Bool {
        SMAppService.mainApp.status == .requiresApproval
    }

    func setEnabled(_ enabled: Bool) -> String? {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled || SMAppService.mainApp.status == .requiresApproval {
                    try SMAppService.mainApp.unregister()
                }
            }
            return nil
        } catch {
            logger.warning("Failed to update Login Item state: \(error.localizedDescription)")
            return "Install BabyLock in Applications to enable Launch at Login."
        }
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
