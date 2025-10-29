import SwiftUI
import SystemConfiguration

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarItem: NSStatusItem?
    var popover: NSPopover?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let statusBarButton = statusBarItem?.button {
            statusBarButton.image = NSImage(systemSymbolName: "network", accessibilityDescription: "Ethernet Status")
            statusBarButton.action = #selector(togglePopover)
        }
        
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: NSView.noIntrinsicMetric)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(rootView: ContentView())
        popover?.setValue(true, forKeyPath: "shouldHideAnchor")
        
        Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.checkConnectionStatus()
        }
    }
    
    private func checkConnectionStatus() {
        guard let button = statusBarItem?.button else {
            return
        }

        var ifaddrs: UnsafeMutablePointer<ifaddrs>?

        guard getifaddrs(&ifaddrs) == 0 else {
            return
        }

        defer {
            freeifaddrs(ifaddrs)
        }

        var isConnected = false
        var current = ifaddrs

        while let interface = current?.pointee {
            let name = String(cString: interface.ifa_name)

            if name.hasPrefix("en") && name != "en0" {
                if interface.ifa_addr.pointee.sa_family == AF_INET {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))

                    if getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len), &hostname, socklen_t(hostname.count), nil, 0, NI_NUMERICHOST) == 0 {
                        let ip = String(cString: hostname)

                        if !ip.isEmpty && ip != "0.0.0.0" {
                            isConnected = true;
                            break
                        }
                    }
                }
            }
            current = interface.ifa_next
        }

        if isConnected {
            button.contentTintColor = nil
            button.appearsDisabled = false
        } else {
            button.appearsDisabled = true
        }
    }
    
    @objc func togglePopover() {
        guard let popover = popover, let statusBarButton = statusBarItem?.button else {
            return
        }
        
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: statusBarButton.bounds, of: statusBarButton, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()

            DispatchQueue.main.async {
                if let window = self.popover?.contentViewController?.view.window {
                    let buttonFrame = statusBarButton.convert(statusBarButton.bounds, to: nil)

                    if let screenFrame = statusBarButton.window?.convertToScreen(buttonFrame) {
                        let popoverHeight = window.frame.height
                        let x = screenFrame.minX - 22
                        let y = screenFrame.minY - popoverHeight + 14
                        
                        window.setFrameOrigin(NSPoint(x: x, y: y))
                    }
                }
            }
        }
    }
}
