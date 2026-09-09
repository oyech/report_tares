import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    let preview = NativePdfPreview()
    let channel = FlutterMethodChannel(name: "report_tares/pdf_preview", binaryMessenger: flutterViewController.engine.binaryMessenger)
    channel.setMethodCallHandler { call, result in preview.handle(call, result: result) }

    super.awakeFromNib()
  }
}


// Own the bitmap context and obtain its finished CGImage before encoding PNG.
// This avoids passing a Swift Data buffer that can remain empty after drawing.
private final class NativePdfPreview {
  private let queue = DispatchQueue(label: "report_tares.pdf_preview")
  private var documents: [String: CGPDFDocument] = [:]

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    queue.async {
      let args = call.arguments as? [String: Any] ?? [:]
      func finish(_ value: Any?) { DispatchQueue.main.async { result(value) } }
      switch call.method {
      case "open":
        guard let bytes = args["bytes"] as? FlutterStandardTypedData,
              let provider = CGDataProvider(data: bytes.data as CFData),
              let document = CGPDFDocument(provider), document.numberOfPages > 0 else {
          finish(FlutterError(code: "invalid_pdf", message: "PDF tidak memiliki halaman yang valid.", details: nil)); return
        }
        let id = UUID().uuidString
        self.documents[id] = document
        finish(["id": id, "pages": document.numberOfPages])
      case "render":
        guard let id = args["id"] as? String, let document = self.documents[id],
              let index = args["page"] as? Int, let page = document.page(at: index + 1) else {
          finish(FlutterError(code: "invalid_page", message: "Halaman PDF tidak ditemukan.", details: nil)); return
        }
        let box = page.getBoxRect(.mediaBox)
        let scale = 110.0 / 72.0
        let rotated = abs(page.rotationAngle) % 180 == 90
        let width = Int(ceil((rotated ? box.height : box.width) * scale))
        let height = Int(ceil((rotated ? box.width : box.height) * scale))
        guard width > 0, height > 0, width <= 4096, height <= 4096,
              let context = CGContext(data: nil, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
          finish(FlutterError(code: "bitmap_failed", message: "Ukuran halaman PDF tidak dapat dirender.", details: nil)); return
        }
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        context.setFillColor(NSColor.white.cgColor)
        context.fill(bounds)
        context.translateBy(x: CGFloat(width) / 2, y: CGFloat(height) / 2)
        context.scaleBy(x: scale, y: scale)
        context.rotate(by: CGFloat(page.rotationAngle) * CGFloat.pi / -180)
        context.translateBy(x: -box.midX, y: -box.midY)
        context.drawPDFPage(page)
        context.flush()
        guard let image = context.makeImage(),
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
          finish(FlutterError(code: "png_failed", message: "Gagal membuat gambar pratinjau.", details: nil)); return
        }
        finish(["png": FlutterStandardTypedData(bytes: png), "width": width, "height": height])
      case "close":
        if let id = args["id"] as? String { self.documents.removeValue(forKey: id) }
        finish(nil)
      default:
        finish(FlutterMethodNotImplemented)
      }
    }
  }
}
