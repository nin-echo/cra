import AppKit

/// SF Symbols made once per name, point size and weight (SymbolImages): the bars set their glyphs again at every sync,
/// and an image view given the image it already shows has nothing to draw.
@main
enum SymbolImagesTests {
    private static var checks = 0

    static func main() {
        let plus = SymbolImages.image("plus", size: 14, weight: .medium)
        expect(plus != nil, "a symbol macOS has is made")
        expect(SymbolImages.image("plus", size: 14, weight: .medium) === plus, "asked for again, it is the same image")
        expect(SymbolImages.image("plus", size: 15, weight: .medium) !== plus, "another size is another image")
        expect(SymbolImages.image("plus", size: 14, weight: .bold) !== plus, "another weight is another image")
        expect(SymbolImages.image("xmark", size: 14, weight: .medium) !== plus, "another symbol is another image")
        let small = SymbolImages.image("plus", size: 8, weight: .medium)?.size ?? .zero
        let large = SymbolImages.image("plus", size: 32, weight: .medium)?.size ?? .zero
        expect(small.width > 0 && large.width > small.width, "each has its own point size (\(small.width) and \(large.width) pt wide)")
        expect(SymbolImages.image("cra.no.such.symbol", size: 14, weight: .medium) == nil, "a name macOS lacks gives none")
        expect(SymbolImages.image("cra.no.such.symbol", size: 14, weight: .medium) == nil, "and still none when asked again")
        print("Symbol images: \(checks) checks passed")
    }

    private static func expect(_ condition: Bool, _ what: String) {
        guard condition else {
            FileHandle.standardError.write(Data("FAILED: \(what)\n".utf8))
            exit(1)
        }
        checks += 1
    }
}
