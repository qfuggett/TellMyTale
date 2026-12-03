import SwiftUI

extension Emotions {
    var emoji: String {
        switch self {
        case .happy: return "😄"
        case .sad: return "😢"
        case .angry: return "😠"
        case .surprised: return "😲"
        case .calm: return "😌"
        case .tired: return "😴"
        case .confused: return "😕"
        case .excited: return "🤩"
        }
    }
    var displayName: String {
        switch self {
        case .happy: return "Happy"
        case .sad: return "Sad"
        case .angry: return "Angry"
        case .surprised: return "Surprised"
        case .calm: return "Calm"
        case .tired: return "Tired"
        case .confused: return "Confused"
        case .excited: return "Excited"
        }
    }
}

struct EmojiMoodPicker: View {
    var title: String = "Today I felt…"
    var onClose: () -> Void
    var onSelect: (Emotions) -> Void
    
    private let columns: [GridItem] = Array(repeating: .init(.fixed(120), spacing: 16), count: 4)
    
    @State private var hoveredEmotion: Emotions? = nil
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    Button {
                        onClose()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Color.navy900)
                            .frame(width: 32, height: 32)
                    }
                    .hardShadow(Color.orange700, y: 2)
                    .accessibilityLabel("Close")
                }
                
                Text(title)
                    .font(.appTitle)
                    .foregroundColor(Color.navy900)
                    .multilineTextAlignment(.center)
                
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(Emotions.allCases, id: \.self) { mood in
                        Button {
                            onSelect(mood)
                        } label: {
                            VStack(spacing: 8) {
                                Text(mood.emoji)
                                    .font(.system(size: 48))
                                Text(mood.displayName)
                                    .font(.buttonMedium)
                                    .foregroundColor(Color.navy900)
                            }
                            .frame(width: 120, height: 120)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.navy900, lineWidth: 2)
                                    .background(
                                        hoveredEmotion == mood ?
                                        RoundedRectangle(cornerRadius: 16).fill(Color.orange100) :
                                        RoundedRectangle(cornerRadius: 16).fill(Color.white)
                                    )
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                        .onHover { hovering in
                            hoveredEmotion = hovering ? mood : nil
                        }
                        .accessibilityLabel(mood.displayName)
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 600)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.15), radius: 12, x: 0, y: 6)
            )
            .padding(32)
        }
        .frame(maxWidth: 620)
        .frame(maxHeight: 520)
    }
}
