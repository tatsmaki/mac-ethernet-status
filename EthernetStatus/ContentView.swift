import SwiftUI

struct ContentView: View {
    @StateObject private var networkManager = NetworkManager()
    @State private var isEthernetEnabled = true
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Ethernet")
                    .font(.headline)
                Spacer()
                Toggle("", isOn: $isEthernetEnabled)
                    .toggleStyle(SwitchToggleStyle())
                    .onChange(of: isEthernetEnabled) { newValue in
                        networkManager.toggleFirstInterface(enabled: newValue)
                    }
                    .onAppear {
                        // Sync toggle state with actual interface state
                        isEthernetEnabled = networkManager.firstInterface?.isConnected ?? false
                    }
                    .onChange(of: networkManager.firstInterface?.isConnected) { newValue in
                        // Update toggle state when interface state changes
                        if let connected = newValue {
                            isEthernetEnabled = connected
                        }
                    }
            }.padding(.horizontal, 8)
            
            Divider()

            VStack(spacing: 0) {
                Button("Network Settings...") {
                    openNetworkSettings()
                }
                .buttonStyle(MenuButton())
                
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(MenuButton())
            }

            VStack(alignment: .leading, spacing: 8) {
                
                HStack {
                    Text("IP Address:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(networkManager.firstInterface?.ipAddress ?? "No IP")
                        .font(.subheadline)
                        .foregroundColor(.primary)
                }
                
                HStack {
                    Text("Status:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(networkManager.firstInterface?.isConnected == true ? "Connected" : "Disconnected")
                        .font(.subheadline)
                        .foregroundColor(networkManager.firstInterface?.isConnected == true ? .green : .red)
                }
                
                HStack {
                    Text("Interface:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(networkManager.firstInterface?.displayName ?? "None")
                        .font(.subheadline)
                        .foregroundColor(.primary)
                }
            }
        }
        .padding()
        .frame(width: 280, height: 220)
    }
    
    private func openNetworkSettings() {
        // Applescript: tell application "System Preferences" to get anchors of current pane
        let prefsURL = URL(string: "x-apple.systempreferences:com.apple.Network-Settings.extension?Ethernet")!
        
        NSWorkspace.shared.open(prefsURL)
    }
}

#Preview {
    ContentView()
}
