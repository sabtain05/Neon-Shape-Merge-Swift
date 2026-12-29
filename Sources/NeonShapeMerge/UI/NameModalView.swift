import SwiftUI

struct NameModalView: View {
    @Binding var text: String
    let isEdit: Bool
    let onSave: (String) -> Void
    let onSecondary: () -> Void

    var body: some View {
        ZStack {
