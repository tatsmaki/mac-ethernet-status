import SwiftUI

struct MenuButton: ButtonStyle {
    @State private var isHovered = false
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .regular))
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 24)
            .background(
                Group {
                    if isHovered {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Color(red: 0.29, green: 0.29, blue: 0.29)) // #4A4A4A
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(Color(red: 0.24, green: 0.24, blue: 0.24), lineWidth: 0.5) // Darker border
                            )
                            .shadow(color: .black.opacity(0.1), radius: 0.5, x: 0, y: 0.5)
                    }
                }
            )
            // .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            // .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isHovered = hovering
                }
            }
            // .padding(.horizontal, 0)
            // .padding(.vertical, 0)
    }
}
