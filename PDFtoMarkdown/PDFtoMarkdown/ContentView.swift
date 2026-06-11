import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var isTargeted = false
    @State private var status: Status = .idle
    @State private var outputURL: URL?

    enum Status { case idle, converting, done(String), error(String) }

    var body: some View {
        VStack(spacing: 20) {
            dropZone
            if case .done = status, let url = outputURL {
                Button("Mostrar en Finder") {
                    NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(minWidth: 440, minHeight: 320)
    }

    private var dropZone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [8]))
                .foregroundColor(isTargeted ? .accentColor : .secondary)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isTargeted ? Color.accentColor.opacity(0.08) : .clear)
                )
            VStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 52))
                    .foregroundColor(isTargeted ? .accentColor : .secondary)
                    .symbolEffect(.rotate, isActive: status == .converting)
                Text(label)
                    .font(.headline)
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDrop(of: [UTType.pdf], isTargeted: $isTargeted, perform: handleDrop)
    }

    private var icon: String {
        switch status {
        case .idle:       "doc.fill"
        case .converting: "arrow.2.circlepath"
        case .done:       "checkmark.circle.fill"
        case .error:      "xmark.circle.fill"
        }
    }

    private var label: String {
        switch status {
        case .idle:           "Arrastra un PDF aquí\n(texto digital y escaneado)"
        case .converting:     "Procesando con Apple Vision…"
        case .done(let name): "✓ \(name)"
        case .error(let m):   "Error: \(m)"
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let p = providers.first else { return false }
        p.loadItem(forTypeIdentifier: UTType.pdf.identifier) { item, _ in
            guard let url = item as? URL else { return }
            DispatchQueue.main.async { startConversion(url: url) }
        }
        return true
    }

    private func startConversion(url: URL) {
        status = .converting
        outputURL = nil
        Task {
            let result = await PDFConverter.convert(url: url)
            await MainActor.run {
                switch result {
                case .success(let out):
                    outputURL = out
                    status = .done(out.lastPathComponent)
                case .failure(let err):
                    status = .error(err.localizedDescription)
                }
            }
        }
    }
}

extension ContentView.Status: Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.converting, .converting): true
        default: false
        }
    }
}
