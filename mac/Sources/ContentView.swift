import SwiftUI
import UniformTypeIdentifiers
import CoreImage
import CoreImage.CIFilterBuiltins

struct ContentView: View {
    @State private var image: NSImage?
    @State private var brand = "Panasonic"
    @State private var model = "S5M2"
    @State private var params = "35mm  F2.8  1/250s  ISO100"
    @State private var ratio = 0.88
    @State private var blur = 85.0
    @State private var corner = 32.0
    @State private var fontScale = 1.0
    @State private var importing = false
    var body: some View {
        HSplitView {
            Form {
                Button("选择照片") { importing = true }
                TextField("品牌", text: $brand)
                TextField("型号", text: $model)
                TextField("参数", text: $params)
                HStack { Button("S5M2") { brand="Panasonic"; model="S5M2" }
                         Button("GR IIIx") { brand="Ricoh"; model="GR IIIx" } }
                HStack { Text("清晰图占比"); Slider(value: $ratio, in: 0.7...0.96) }
                HStack { Text("模糊"); Slider(value: $blur, in: 10...180) }
                HStack { Text("圆角"); Slider(value: $corner, in: 0...80) }
                HStack { Text("字号"); Slider(value: $fontScale, in: 0.6...1.6) }
                Button("导出 JPG") { export() }.disabled(image == nil)
            }.frame(width: 300).padding()
            ZStack {
                if let out = render() {
                    Image(nsImage: out).resizable().scaledToFit().padding()
                } else {
                    Text("把照片拖到这里，或点左侧选择照片").foregroundStyle(.secondary)
                }
            }.frame(minWidth: 500, minHeight: 600)
        }
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            guard let p = providers.first else { return false }
            _ = p.loadObject(ofClass: URL.self) { url, _ in
                if let url, let img = NSImage(contentsOf: url) {
                    DispatchQueue.main.async { image = img }
                }
            }
            return true
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.image]) { result in
            if case .success(let url) = result, let img = NSImage(contentsOf: url) { image = img }
        }
    }
    func render() -> NSImage? {
        guard let img = image, let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let W = CGFloat(cg.width), H = CGFloat(cg.height)
        let fgW = W * ratio, fgH = fgW * H / W, slackY = H - fgH
        guard slackY > 0 else { return img }
        var bg = img
        let ci = CIImage(cgImage: cg)
        let f = CIFilter.gaussianBlur(); f.inputImage = ci.clampedToExtent(); f.radius = Float(blur * W / 1200)
        if let out = f.outputImage?.cropped(to: ci.extent),
           let bcg = CIContext().createCGImage(out, from: ci.extent) {
            bg = NSImage(cgImage: bcg, size: NSSize(width: W, height: H))
        }
        let result = NSImage(size: NSSize(width: W, height: H))
        result.lockFocus()
        bg.draw(in: NSRect(x: 0, y: 0, width: W, height: H))
        NSColor.white.withAlphaComponent(0.22).setFill()
        NSRect(x: 0, y: 0, width: W, height: H).fill()
        let fx = (W-fgW)/2, fy = slackY/2, r = min(W,H) * corner / 1000
        let path = NSBezierPath(roundedRect: NSRect(x: fx, y: fy, width: fgW, height: fgH), xRadius: r, yRadius: r)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
        shadow.shadowBlurRadius = min(W,H)*0.02; shadow.shadowOffset = NSSize(width: 0, height: -min(W,H)*0.008)
        shadow.set(); NSColor.white.setFill(); path.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.saveGraphicsState(); path.addClip()
        img.draw(in: NSRect(x: fx, y: fy, width: fgW, height: fgH))
        NSGraphicsContext.restoreGraphicsState()
        let foot = slackY/2, base = min(foot*0.40, W*0.045) * fontScale
        let bFont = NSFontManager.shared.convert(NSFont.systemFont(ofSize: base), toHaveTrait: [.boldFontMask, .italicFontMask])
        let mFont = NSFont.systemFont(ofSize: base*0.72)
        let pFont = NSFont.systemFont(ofSize: base*0.62)
        let sh = NSShadow(); sh.shadowColor = NSColor.black.withAlphaComponent(0.25); sh.shadowBlurRadius = 6
        let bw = (brand as NSString).size(withAttributes: [.font: bFont]).width
        let mw = (model as NSString).size(withAttributes: [.font: mFont]).width
        let x = (W-bw-mw-14)/2
        (brand as NSString).draw(at: NSPoint(x: x, y: foot*0.52), withAttributes: [.font: bFont, .foregroundColor: NSColor.white, .shadow: sh])
        (model as NSString).draw(at: NSPoint(x: x+bw+14, y: foot*0.52), withAttributes: [.font: mFont, .foregroundColor: NSColor.white, .shadow: sh])
        let pw = (params as NSString).size(withAttributes: [.font: pFont]).width
        (params as NSString).draw(at: NSPoint(x: (W-pw)/2, y: foot*0.18), withAttributes: [.font: pFont, .foregroundColor: NSColor.white, .shadow: sh])
        result.unlockFocus()
        return result
    }
    func export() {
        guard let out = render(), let tiff = out.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let data = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.94]) else { return }
        let panel = NSSavePanel(); panel.nameFieldStringValue = "毛玻璃水印.jpg"
        panel.allowedContentTypes = [.jpeg]
        if panel.runModal() == .OK, let url = panel.url { try? data.write(to: url) }
    }
}
