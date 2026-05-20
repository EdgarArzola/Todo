import SwiftUI

/// Renders a `Toast` value as a rounded banner. Stateless — owning view
/// controls presentation and dismissal via `ToastModifier`.
struct ToastView: View {
    let toast: Toast

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: toast.style.systemImage)
                .font(.title2)
                .foregroundStyle(toast.style.tint)

            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title)
                    .font(.subheadline.weight(.semibold))
                if let description = toast.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(toast.style.tint.opacity(0.35), lineWidth: 2)
        )
        .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
        .padding(.horizontal, 16)
    }
}

/// View modifier that overlays a `ToastView` whenever the bound `Toast?` is
/// non-nil. Auto-dismisses after `duration` seconds; tapping also dismisses.
private struct ToastModifier: ViewModifier {
    @Binding var toast: Toast?
    let duration: TimeInterval

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let toast {
                ToastView(toast: toast)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: toast.id) {
                        try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
                        withAnimation { self.toast = nil }
                    }
                    .onTapGesture {
                        withAnimation { self.toast = nil }
                    }
            }
        }
        .animation(.spring(duration: 0.35), value: toast)
    }
}

extension View {
    /// Attaches the toast overlay to this view. Pass a binding to the
    /// optional toast value owned by your view model.
    func toast(_ toast: Binding<Toast?>, duration: TimeInterval = 3) -> some View {
        modifier(ToastModifier(toast: toast, duration: duration))
    }
}

#Preview {
    VStack {
        ToastView(toast: .success("Saved", description: "Your changes were saved."))
        ToastView(toast: .failure("Save failed", description: "Could not write to the database."))
    }
    .padding()
}
