import ServiceManagement

enum LaunchAtLoginController {
    static var isAvailable: Bool {
#if DEBUG
        false
#else
        Bundle.main.bundleURL.pathExtension == "app"
#endif
    }

    static var status: SMAppService.Status {
        isAvailable ? SMAppService.mainApp.status : .notRegistered
    }

    static func setEnabled(_ enabled: Bool) throws {
        guard isAvailable else { return }
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
