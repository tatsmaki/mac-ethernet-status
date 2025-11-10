import Foundation
import Network
import SystemConfiguration
import IOKit
import IOKit.network

struct NetworkInterface {
    let name: String
    let isActive: Bool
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

        let scpref = SCPreferencesCreate(nil, "EthernetStatus" as CFString, nil)
        let netset = SCNetworkSetCopyCurrent(scpref!)
        let netservs = SCNetworkSetGetServiceOrder(netset!)! as NSArray
        print("SCNetworkSetGetServiceOrder:")
        
        for id in netservs {
            let service = SCNetworkServiceCopy(scpref!, id as! CFString)!
            let interface: SCNetworkInterface! = SCNetworkServiceGetInterface(service)
      
            let serviceName = SCNetworkServiceGetName(service)
            let isActive = SCNetworkServiceGetEnabled(service)
            let type: NSString? = SCNetworkInterfaceGetInterfaceType(interface)
            // let hidden: Bool? = interface!.hidden

            if type != "Ethernet" {
                continue
            }
                
            // var object: SCNetworkInterface? = interface
            print("\(serviceName)")

            let networkInterface = NetworkInterface(
                name: serviceName as! String,
                isActive: isActive
            )
            
            detectedInterfaces.append(networkInterface)
        }
  
        DispatchQueue.main.async {
            self.interfaces = detectedInterfaces
            self.firstInterface = detectedInterfaces.first
        }
    }
    
    private func isEthernetInterface(_ name: String) -> Bool {
        return false
    }
}
