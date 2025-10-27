import SwiftUI

struct ContentView: View {
    @StateObject private var networkManager = NetworkManager()
    
    // Computed property to determine if Ethernet is enabled based on active interfaces
    private var isEthernetEnabled: Bool {
        return networkManager.interfaces.contains { $0.isConnected }
    }
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text("Ethernet")
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                Toggle("", isOn: .constant(isEthernetEnabled))
                    .disabled(true)
                    .toggleStyle(SwitchToggleStyle())
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("Connections")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.gray.opacity(0.9))
                    .padding(.horizontal, 6)
                ForEach(Array(networkManager.interfaces.enumerated()), id: \.offset) { index, interface in
                    Button {
                        
                    } label: {
                        HStack {
                            Image(systemName: "network")
                                .foregroundColor(.white)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(interface.isConnected ? Color.blue : Color.gray.opacity(0.3)))
                            Text("\(interface.name) - \(interface.port)")
                        }
                    }
                    .buttonStyle(MenuButton(height: 32))
                   .disabled(true)
                }
            }
            .padding(.vertical, 4)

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
        }
        .padding(.horizontal,4)
        .padding(.vertical,4)
        .frame(width: 320)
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
