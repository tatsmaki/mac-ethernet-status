import SwiftUI

struct MenuButton: ButtonStyle {
    @State private var isHovered = false
    let height: CGFloat
    
    init(height: CGFloat = 24) {
        self.height = height
    }
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .regular))
            .foregroundColor(.primary)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: height)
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
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.15)) {
                    isHovered = hovering
                }
            }
    }
}
