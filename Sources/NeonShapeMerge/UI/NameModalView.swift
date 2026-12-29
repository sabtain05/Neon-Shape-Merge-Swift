import SwiftUI

struct NameModalView: View {
    @Binding var text: String
    let isEdit: Bool
    let onSave: (String) -> Void
    let onSecondary: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.78)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                Text("NEON NETWORK")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(GameConstants.neonCyan)
                    .tracking(0.8)

                Text("Enter your username for Global & Daily Leaderboards")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.68))
                    .multilineTextAlignment(.center)

                TextField("Type username...", text: $text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 14)
                    .background(Color(red: 8 / 255, green: 13 / 255, blue: 28 / 255))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(GameConstants.neonCyan.opacity(0.55), lineWidth: 1.2)
                    )
                    .cornerRadius(10)
                    .onChange(of: text) { newValue in
                        if newValue.count > 15 {
                            text = String(newValue.prefix(15))
                        }
                    }

                HStack(spacing: 10) {
                    Button(action: onSecondary) {
                        Text(isEdit ? "CANCEL" : "GUEST")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.85))
                            .padding(.vertical, 12)
                            .padding(.horizontal, 16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(.white.opacity(0.28), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        onSave(text)
                    } label: {
                        Text("SAVE & PLAY")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundColor(Color(red: 6 / 255, green: 16 / 255, blue: 31 / 255))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(GameConstants.neonCyan)
                            .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(22)
            .background(Color(red: 15 / 255, green: 22 / 255, blue: 44 / 255).opacity(0.97))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(GameConstants.neonCyan.opacity(0.5), lineWidth: 1.2)
            )
            .cornerRadius(16)
            .shadow(color: GameConstants.neonCyan.opacity(0.22), radius: 24)
            .padding(.horizontal, 26)
        }
    }
}
