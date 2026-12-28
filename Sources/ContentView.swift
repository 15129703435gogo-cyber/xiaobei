import SwiftUI
import PhotosUI
import CoreImage
import CoreImage.CIFilterBuiltins

struct ContentView: View {
    @State private var item: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var brand = "Panasonic"
    @State private var model = "S5M2"
    @State private var params = "35mm  F2.8  1/250s  ISO100"
    @State private var ratio = 0.88
    @State private var blur = 85.0
    @State private var fontScale = 1.0
    @State private var saved = false
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let out = render() {
                        Image(uiImage: out).resizable().scaledToFit().cornerRadius(12)
                    } else {
                        Text("选择一张照片开始").foregroundStyle(.secondary)
                    }
                    PhotosPicker(selection: $item, matching: .images) { Label("选择照片", systemImage: "photo") }
                }
                Section("水印文字") {
                    TextField("品牌", text: $brand)
                    TextField("型号", text: $model)
                    TextField("参数", text: $params)
                    HStack { Button("S5M2") { brand="Panasonic"; model="S5M2" }
                             Button("GR IIIx") { brand="Ricoh"; model="GR IIIx" } }
                }
                Section("效果") {
                    HStack { Text("清晰图占比"); Slider(value: $ratio, in: 0.7...0.96) }
                    HStack { Text("模糊"); Slider(value: $blur, in: 10...180) }
                    HStack { Text("字号"); Slider(value: $fontScale, in: 0.6...1.6) }
                }
                Button("保存到相册") {
                    if let out = render() { UIImageWriteToSavedPhotosAlbum(out, nil, nil, nil); saved = true }
                }.disabled(image == nil)
            }
            .navigationTitle("毛玻璃水印")
            .alert("已保存到相册", isPresented: $saved) { Button("好", role: .cancel) {} }
            .onChange(of: item) { _, new in
                Task { if let data = try? await new?.loadTransferable(type: Data.self) { image = UIImage(data: data) } }
            }
        }
    }
    func render() -> UIImage? {
        guard let img = image else { return nil }
        let W = img.size.width, H = img.size.height
        let fgW = W * ratio, fgH = fgW * H / W, slackY = H - fgH
        guard slackY > 0 else { return img }
        let ctx = CIContext()
        var bg = img
        if let ci = CIImage(image: img) {
            let f = CIFilter.gaussianBlur(); f.inputImage = ci.clampedToExtent(); f.radius = Float(blur * W / 1200)
            if let out = f.outputImage?.cropped(to: ci.extent), let cg = ctx.createCGImage(out, from: ci.extent) {
                bg = UIImage(cgImage: cg, scale: img.scale, orientation: img.imageOrientation)
            }
        }
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: W, height: H))
        return renderer.image { _ in
            bg.draw(in: CGRect(x: 0, y: 0, width: W, height: H))
            UIColor.white.withAlphaComponent(0.22).setFill()
            UIRectFill(CGRect(x: 0, y: 0, width: W, height: H))
            img.draw(in: CGRect(x: (W-fgW)/2, y: slackY/2, width: fgW, height: fgH))
            let foot = slackY/2, base = min(foot*0.40, W*0.045) * fontScale
            let shadow = NSShadow(); shadow.shadowColor = UIColor.black.withAlphaComponent(0.25); shadow.shadowBlurRadius = 6
            let bFont = UIFont.italicSystemFont(ofSize: base).withTraits(.traitBold)
            let mFont = UIFont.systemFont(ofSize: base*0.72)
            let pFont = UIFont.systemFont(ofSize: base*0.62)
            let bw = (brand as NSString).size(withAttributes: [.font: bFont]).width
            let mw = (model as NSString).size(withAttributes: [.font: mFont]).width
            let x = (W-bw-mw-14)/2, y = H-foot+foot*0.18
            (brand as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: [.font: bFont, .foregroundColor: UIColor.white, .shadow: shadow])
            (model as NSString).draw(at: CGPoint(x: x+bw+14, y: y+base*0.2), withAttributes: [.font: mFont, .foregroundColor: UIColor.white, .shadow: shadow])
            let pw = (params as NSString).size(withAttributes: [.font: pFont]).width
            (params as NSString).draw(at: CGPoint(x: (W-pw)/2, y: H-foot+foot*0.60), withAttributes: [.font: pFont, .foregroundColor: UIColor.white, .shadow: shadow])
        }
    }
}
extension UIFont {
    func withTraits(_ traits: UIFontDescriptor.SymbolicTraits) -> UIFont {
        guard let d = fontDescriptor.withSymbolicTraits(fontDescriptor.symbolicTraits.union(traits)) else { return self }
        return UIFont(descriptor: d, size: pointSize)
    }
}
