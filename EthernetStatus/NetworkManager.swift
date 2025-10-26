import Foundation
import Network
import SystemConfiguration
import IOKit
import IOKit.network

struct NetworkInterface {
    let name: String
    let displayName: String
    let ipAddress: String
    let isConnected: Bool
    let interfaceType: String
}

class NetworkManager: ObservableObject {
    @Published var interfaces: [NetworkInterface] = []
    @Published var firstInterface: NetworkInterface?
    
    init() {
        detectNetworkInterfaces()
    }
    
    func detectNetworkInterfaces() {
        var detectedInterfaces: [NetworkInterface] = []
        var ifaddrs: UnsafeMutablePointer<ifaddrs>?

        guard getifaddrs(&ifaddrs) == 0 else {
            print("Failed to get network interfaces")
            return
        }
        
        defer { 
            freeifaddrs(ifaddrs)
        }
        
        var current = ifaddrs

        while let interface = current?.pointee {
            let name = String(cString: interface.ifa_name)
            print("Found interface: \(name)")
            
            // Filter for actual Ethernet interfaces - exclude WiFi, Thunderbolt, and other non-Ethernet
            if isEthernetInterface(name) {
                let family = interface.ifa_addr.pointee.sa_family
                var ipAddress = "No IP"
                var isConnected = false
                
                // Try to get IPv4 address if available
                if family == AF_INET {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    let result = getnameinfo(
                        interface.ifa_addr,
                        socklen_t(interface.ifa_addr.pointee.sa_len),
                        &hostname,
                        socklen_t(hostname.count),
                        nil,
                        0,
                        NI_NUMERICHOST
                    )
                    
                    if result == 0 {
                        ipAddress = String(cString: hostname)
                        isConnected = !ipAddress.isEmpty && ipAddress != "0.0.0.0"
                    }
                }
                
                let interfaceType = determineInterfaceType(name: name)
                let displayName = getDisplayNameForInterface(name)
                print("Interface: \(name) -> Display Name: \(displayName) -> IP: \(ipAddress)")
                
                let networkInterface = NetworkInterface(
                    name: name,
                    displayName: displayName,
                    ipAddress: ipAddress,
                    isConnected: isConnected,
                    interfaceType: interfaceType
                )
                
                detectedInterfaces.append(networkInterface)
            }
            
            current = interface.ifa_next
        }
        
        // Filter out non-Ethernet interfaces based on display name
        let ethernetInterfaces = detectedInterfaces.filter { interface in
            let displayName = interface.displayName.lowercased()
            return displayName.contains("ethernet") || 
                   displayName.contains("lan") ||
                   displayName.contains("usb") ||
                   interface.name == "en10" // Specifically include en10 (USB 10/100/1G/2.5G LAN)
        }
        
        // Sort interfaces by name to get consistent ordering
        let sortedInterfaces = ethernetInterfaces.sorted { $0.name < $1.name }
        
        print("Total interfaces found: \(detectedInterfaces.count)")
        print("Ethernet interfaces after filtering: \(sortedInterfaces.count)")
        for interface in sortedInterfaces {
            print("  - \(interface.name): \(interface.displayName) (\(interface.ipAddress))")
        }
        
        DispatchQueue.main.async {
            self.interfaces = sortedInterfaces
            self.firstInterface = sortedInterfaces.first
        }
    }
    
    private func isEthernetInterface(_ name: String) -> Bool {
        // Skip Wi-Fi (en0)
        if name == "en0" {
            return false
        }
        
        // Skip Thunderbolt interfaces (bridge0, en1, en2, en3 are typically Thunderbolt)
        if name == "bridge0" || name == "en1" || name == "en2" || name == "en3" {
            return false
        }
        
        // Skip loopback
        if name == "lo0" {
            return false
        }
        
        // Look for actual Ethernet interfaces (en4, en5, en6, en10, etc.)
        // These are typically USB Ethernet adapters or built-in Ethernet
        if name.hasPrefix("en") {
            // For now, accept all en interfaces except the ones we explicitly excluded
            // The display name filtering will happen later during interface creation
            return true
        }
        
        return false
    }
    
    private func determineInterfaceType(name: String) -> String {
        if name.hasPrefix("en") {
            return "Ethernet"
        } else {
            return "Unknown"
        }
    }
    
    private func getDisplayNameForInterface(_ interfaceName: String) -> String {
        // First try to get the name from System Configuration
        if let displayName = getDisplayNameFromSystemConfig(interfaceName) {
            return displayName
        }
        
        // Try to get the name from networksetup command
        if let displayName = getDisplayNameFromIOKit(interfaceName) {
            return displayName
        }
        
        // Fallback: return the interface name if no display name found
        return interfaceName
    }
    
    private func getDisplayNameFromSystemConfig(_ interfaceName: String) -> String? {
        guard let store = SCDynamicStoreCreate(nil, "NetworkManager" as CFString, nil, nil) else {
            return nil
        }
        
        // Try different keys to find the service
        let keys = [
            "State:/Network/Global/IPv4",
            "Setup:/Network/Global/IPv4"
        ]
        
        for key in keys {
            guard let services = SCDynamicStoreCopyValue(store, key as CFString) as? [String: Any] else {
                continue
            }
            
            // Check service order
            if let serviceOrder = services["ServiceOrder"] as? [String] {
                for serviceID in serviceOrder {
                    let serviceKey = "Setup:/Network/Service/\(serviceID)"
                    if let service = SCDynamicStoreCopyValue(store, serviceKey as CFString) as? [String: Any],
                       let interface = service["Interface"] as? [String: Any],
                       let name = interface["DeviceName"] as? String,
                       name == interfaceName,
                       let displayName = service["UserDefinedName"] as? String,
                       !displayName.isEmpty {
                        return displayName
                    }
                }
            }
            
            // Check all services directly
            for (key, value) in services {
                if key.hasPrefix("ServiceOrder") { continue }
                if let service = value as? [String: Any],
                   let interface = service["Interface"] as? [String: Any],
                   let name = interface["DeviceName"] as? String,
                   name == interfaceName,
                   let displayName = service["UserDefinedName"] as? String,
                   !displayName.isEmpty {
                    return displayName
                }
            }
        }
        
        return nil
    }
    
    private func getDisplayNameFromIOKit(_ interfaceName: String) -> String? {
        // Use networksetup command to get the service name
        let process = Process()
        process.launchPath = "/usr/sbin/networksetup"
        process.arguments = ["-listallhardwareports"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let output = String(data: data, encoding: .utf8) {
                return parseNetworksetupOutput(output, forInterface: interfaceName)
            }
        } catch {
            print("Failed to run networksetup: \(error)")
        }
        
        return nil
    }
    
    private func parseNetworksetupOutput(_ output: String, forInterface interfaceName: String) -> String? {
        let lines = output.components(separatedBy: .newlines)
        var currentServiceName: String?
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            
            // Look for hardware port lines (they contain the service names)
            if trimmedLine.hasPrefix("Hardware Port:") {
                let serviceName = String(trimmedLine.dropFirst("Hardware Port: ".count))
                currentServiceName = serviceName
            }
            // Look for device lines that match our interface
            else if trimmedLine.hasPrefix("Device:") {
                let deviceName = String(trimmedLine.dropFirst("Device: ".count))
                if deviceName == interfaceName {
                    return currentServiceName
                }
            }
        }
        
        return nil
    }
    
    
    func refresh() {
        detectNetworkInterfaces()
    }
    
    func toggleFirstInterface(enabled: Bool) {
        guard let firstInterface = firstInterface else { return }
        
        let interfaceName = firstInterface.name
        
        // Use ifconfig command to bring interface up or down
        let command = enabled ? "up" : "down"
        let process = Process()
        process.launchPath = "/sbin/ifconfig"
        process.arguments = [interfaceName, command]
        
        do {
            try process.run()
            process.waitUntilExit()
            
            // Refresh the interface list after toggling
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.detectNetworkInterfaces()
            }
        } catch {
            print("Failed to toggle interface \(interfaceName): \(error)")
        }
    }
}
