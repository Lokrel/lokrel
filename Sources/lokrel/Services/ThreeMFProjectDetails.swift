import Foundation
import ImageIO
import ZIPFoundation

struct ThreeMFProjectDetails: Sendable {
    enum Category: String, CaseIterable, Sendable {
        case model = "Model Pictures"
        case profile = "Profile Pictures"
        case plates = "Print Plates"
        case assembly = "Assembly Guide"
        case materials = "Bill of Materials"
        case other = "Other Attachments"
    }

    struct Asset: Identifiable, Sendable {
        let path: String
        let category: Category
        var id: String { path }
        var name: String { (path as NSString).lastPathComponent }
        var isImage: Bool { ThreeMFProjectDetails.imageExtensions.contains((name as NSString).pathExtension.lowercased()) }
    }

    let metadata: ExtractedModelMetadata
    let sourceURL: String?
    let sourceIdentity: String?
    let assets: [Asset]

    private static let imageExtensions: Set<String> = ["png", "jpeg", "jpg", "webp", "gif", "heic"]
    private static let attachmentExtensions: Set<String> = ["pdf", "txt", "md", "csv"]

    static func read(_ file: ModelFile) throws -> Self {
        let metadata = try ThreeMFMetadataService.extract(fileURL: file.url, preservingRichText: true)
        let archive = try Archive(url: file.url, accessMode: .read)
        let assets = archive.compactMap { entry -> Asset? in
            guard entry.type == .file else { return nil }
            let path = entry.path.lowercased()
            let ext = (path as NSString).pathExtension
            let isImage = imageExtensions.contains(ext)
            let category: Category
            switch path {
            case _ where path.hasPrefix("auxiliaries/model pictures/"): category = .model
            case _ where path.hasPrefix("auxiliaries/profile pictures/"): category = .profile
            case _ where path.hasPrefix("auxiliaries/assembly guide/"): category = .assembly
            case _ where path.hasPrefix("auxiliaries/bill of materials/"): category = .materials
            case _ where path.hasPrefix("auxiliaries/others/"): category = .other
            case _ where path.range(of: #"^metadata/plate_[0-9]+\.(png|jpe?g|webp)$"#, options: .regularExpression) != nil:
                category = .plates
            default: return nil
            }
            guard isImage || attachmentExtensions.contains(ext) else { return nil }
            return Asset(path: entry.path, category: category)
        }.sorted { first, second in
            let cover = metadata.value(named: first.category == .profile ? "ProfileCover" : "DesignerCover")
            if first.category == second.category, let cover {
                let filename = (cover as NSString).lastPathComponent
                if (first.name == filename) != (second.name == filename) { return first.name == filename }
            }
            return first.path.localizedStandardCompare(second.path) == .orderedAscending
        }
        let source = ModelSourceResolver.resolve(fileURL: file.url, metadata: metadata)
        return Self(metadata: metadata, sourceURL: source.modelURL, sourceIdentity: source.identity, assets: assets)
    }

    static func preview(_ asset: Asset, in url: URL, maxPixels: Int) throws -> CGImage? {
        let data = try readAsset(asset, in: url)
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels
        ] as CFDictionary)
    }

    static func exportAttachment(_ asset: Asset, in url: URL) throws -> URL {
        guard attachmentExtensions.contains((asset.name as NSString).pathExtension.lowercased()) else {
            throw CocoaError(.fileReadUnsupportedScheme)
        }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("lokrel-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        let target = folder.appendingPathComponent(asset.name)
        try readAsset(asset, in: url).write(to: target, options: .atomic)
        return target
    }

    private static func readAsset(_ asset: Asset, in url: URL) throws -> Data {
        let archive = try Archive(url: url, accessMode: .read)
        guard let entry = archive[asset.path], entry.type == .file,
              entry.uncompressedSize <= 25 * 1024 * 1024 else { throw CocoaError(.fileReadCorruptFile) }
        var data = Data()
        _ = try archive.extract(entry) { data.append($0) }
        return data
    }
}
