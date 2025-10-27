import Foundation
import Network
import SystemConfiguration
import IOKit
import IOKit.network

struct NetworkInterface {
    let port: String
    let name: String
    let ipAddress: String
    let isConnected: Bool
}

class NetworkManager: ObservableObject {
    @Published var interfaces: [NetworkInterface] = []
    @Published var firstInterface: NetworkInterface?
    
    private var pollingTimer: Timer?
    
    init() {
        detectNetworkInterfaces()
        startPolling()
    }
    
    deinit {
        stopPolling()
    }
 
    private func startPolling() {
        pollingTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.detectNetworkInterfaces()
        }
    }
    
    private func stopPolling() {
        pollingTimer?.invalidate()
        pollingTimer = nil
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
            let port = String(cString: interface.ifa_name)
            
            // Filter for actual Ethernet interfaces - exclude WiFi, Thunderbolt, and other non-Ethernet
            if isEthernetInterface(port) {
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
                
                let name = getDisplayNameForInterface(port) ?? ""
                print("Interface: \(port) -> Display Name: \(name) -> IP: \(ipAddress)")

                if name == "" {
                    continue
                }
                
                let networkInterface = NetworkInterface(
                    port: port,
                    name: name,
                    ipAddress: ipAddress,
                    isConnected: isConnected
                )
                
                detectedInterfaces.append(networkInterface)
            }
            
            current = interface.ifa_next
        }
        
        // Filter out non-Ethernet interfaces based on display name
        let ethernetInterfaces = detectedInterfaces.filter { interface in
            let displayName = interface.name.lowercased()
            return displayName.contains("lan") ||
                   displayName.contains("usb") ||
                   interface.name == "en10" // Specifically include en10 (USB 10/100/1G/2.5G LAN)
        }
        
        // Deduplicate interfaces by port name - keep the one with the best connection status
        let uniqueInterfaces = Dictionary(grouping: ethernetInterfaces, by: { $0.port })
            .compactMapValues { interfaces in
                // Prefer interfaces with IP addresses, then by name
                interfaces.max { first, second in
                    if first.isConnected != second.isConnected {
                        return !first.isConnected && second.isConnected
                    }
                    return first.name < second.name
                }
            }
            .values
        
        // Sort interfaces by name to get consistent ordering
        let sortedInterfaces = Array(uniqueInterfaces).sorted { $0.name < $1.name }
        
        print("Total interfaces found: \(detectedInterfaces.count)")
        print("Ethernet interfaces after filtering: \(sortedInterfaces.count)")
        for interface in sortedInterfaces {
            print("  - \(interface.port): \(interface.name) (\(interface.ipAddress))")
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
//        if name == "bridge0" || name == "en1" || name == "en2" || name == "en3" {
//            return false
//        }
        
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
    
    private func getDisplayNameForInterface(_ interfaceName: String) -> String? {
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
}
