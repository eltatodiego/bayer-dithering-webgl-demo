import PDFKit
import Vision
import AppKit
import Foundation

enum PDFConverter {
    enum Fail: LocalizedError {
        case cannotOpen, cannotWrite
        var errorDescription: String? {
            self == .cannotOpen ? "No se pudo abrir el PDF" : "No se pudo guardar el archivo"
        }
    }

    // Entry point — always runs on a background thread
    static func convert(url: URL) async -> Result<URL, Error> {
        guard let pdf = PDFDocument(url: url) else { return .failure(Fail.cannotOpen) }

        let title = url.deletingPathExtension().lastPathComponent
        var pages: [String] = []

        for i in 0..<pdf.pageCount {
            guard let page = pdf.page(at: i) else { continue }
            let text = await extractText(from: page)
            if !text.isEmpty { pages.append(text) }
        }

        let markdown = buildMarkdown(title: title, pages: pages, pageCount: pdf.pageCount)
        let output = url.deletingPathExtension().appendingPathExtension("md")

        do {
            try markdown.write(to: output, atomically: true, encoding: .utf8)
            return .success(output)
        } catch {
            return .failure(Fail.cannotWrite)
        }
    }

    // Uses PDFKit text first; falls back to Vision OCR (Apple on-device AI)
    private static func extractText(from page: PDFPage) async -> String {
        let native = page.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        // Heuristic: fewer than 80 chars likely means the page is image-based
        guard native.count < 80 else { return native }
        return await visionOCR(page: page)
    }

    // Vision OCR — runs Apple's on-device neural text recognition
    private static func visionOCR(page: PDFPage) async -> String {
        guard let cgImage = renderPage(page) else { return "" }

        return await withCheckedContinuation { cont in
            let request = VNRecognizeTextRequest { req, _ in
                let lines = (req.results as? [VNRecognizedTextObservation])?
                    .sorted { $0.boundingBox.minY > $1.boundingBox.minY } // top → bottom
                    .compactMap { $0.topCandidates(1).first?.string } ?? []
                cont.resume(returning: lines.joined(separator: "\n"))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["es-ES", "en-US"]

            try? VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
        }
    }

    // Renders a PDF page to CGImage at 2× for good OCR accuracy
    private static func renderPage(_ page: PDFPage) -> CGImage? {
        let rect = page.bounds(for: .mediaBox)
        let scale: CGFloat = 2.0
        let w = Int(rect.width * scale), h = Int(rect.height * scale)

        guard let ctx = CGContext(
            data: nil, width: w, height: h,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        ctx.scaleBy(x: scale, y: scale)

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        page.draw(with: .mediaBox, to: ctx)
        NSGraphicsContext.restoreGraphicsState()

        return ctx.makeImage()
    }

    private static func buildMarkdown(title: String, pages: [String], pageCount: Int) -> String {
        var out = "# \(title)\n\n"
        for (i, text) in pages.enumerated() {
            if pageCount > 1 { out += "## Página \(i + 1)\n\n" }
            out += normalise(text) + "\n\n---\n\n"
        }
        return out
    }

    // Collapses intra-paragraph line breaks; keeps paragraph gaps
    private static func normalise(_ text: String) -> String {
        text.components(separatedBy: "\n\n")
            .map { block in
                block.components(separatedBy: .newlines)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
            }
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
    }
}
