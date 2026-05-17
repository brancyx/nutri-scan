import SwiftUI
import UIKit

struct ImageConfirmationView: View {
    @Environment(\.dismiss) private var dismiss

    let image: UIImage
    let onConfirm: (String) -> Void
    let onCancel: () -> Void

    @State private var additionalContext: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .cornerRadius(12)
                        .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Additional context")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text("Help the AI be more accurate — e.g. \"small portion\", \"Thai green curry\", \"homemade\".")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Optional", text: $additionalContext, axis: .vertical)
                            .lineLimit(3...6)
                            .textFieldStyle(.roundedBorder)
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Confirm Image")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Analyze") {
                        onConfirm(additionalContext.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
