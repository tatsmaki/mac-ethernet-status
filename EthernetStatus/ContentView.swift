import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Ethernet")
                    .font(.headline)
                Spacer()
            }
            
            Divider()

            Button("Network Settings...") {
                openNetworkSettings()
            }
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Status:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("Connected")
                        .font(.subheadline)
                        .foregroundColor(.green)
                }
                
                HStack {
                    Text("Interface:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("en0")
                        .font(.subheadline)
                }
                
                HStack {
                    Text("IP Address:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("192.168.1.100")
                        .font(.subheadline)
                        .foregroundColor(.primary)
                }
            }
        }
        .padding()
        .frame(width: 280, height: 180)
    }
    
    private func openNetworkSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.network")!
        NSWorkspace.shared.open(url)
    }
}

#Preview {
    ContentView()
}
