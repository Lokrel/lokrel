import Foundation
import SceneKit
import ZIPFoundation

enum ThreeMFGeometry {
    static func rootModelPath(in archive: Archive) -> String? {
        if let entry = archive["_rels/.rels"], entry.uncompressedSize < 1_000_000 {
            var data = Data()
            if (try? archive.extract(entry, consumer: { data.append($0) })) != nil {
                let relations = RelationshipParser()
                let parser = XMLParser(data: data)
                parser.delegate = relations
                parser.shouldResolveExternalEntities = false
                if parser.parse(), let root = relations.modelPath { return root }
            }
        }
        return archive.first { $0.path.lowercased() == "3d/3dmodel.model" }?.path
    }

    static func modelNode(fileURL: URL, material: SCNMaterial) throws -> SCNNode {
        let archive = try Archive(url: fileURL, accessMode: .read)
        guard let rootPath = rootModelPath(in: archive) else { throw ModelPreviewError.invalidFile }
        let entries = Dictionary(archive.map { ($0.path, $0) }, uniquingKeysWith: { first, _ in first })
        var parts: [String: PartParser] = [:]
        var geometries: [ObjectKey: SCNGeometry] = [:]
        var expandedNodes = 0
        var remainingBytes: UInt64 = 512 * 1024 * 1024

        func loadPart(_ path: String) throws -> PartParser {
            if let cached = parts[path] { return cached }
            guard let entry = entries[path], entry.type == .file, entry.uncompressedSize <= remainingBytes else { throw ModelPreviewError.invalidFile }
            remainingBytes -= entry.uncompressedSize
            let temporary = FileManager.default.temporaryDirectory.appendingPathComponent("lokrel-" + UUID().uuidString + ".model")
            defer { try? FileManager.default.removeItem(at: temporary) }
            _ = try archive.extract(entry, to: temporary)
            let part = PartParser()
            guard let parser = XMLParser(contentsOf: temporary) else { throw ModelPreviewError.invalidFile }
            parser.delegate = part
            parser.shouldResolveExternalEntities = false
            guard parser.parse(), !part.invalid else { throw ModelPreviewError.invalidFile }
            parts[path] = part
            return part
        }

        func expand(_ placement: Placement, in path: String, ancestors: Set<ObjectKey>) throws -> SCNNode {
            let resolvedPath = placement.path ?? path
            let key = ObjectKey(path: resolvedPath, id: placement.id)
            expandedNodes += 1
            guard expandedNodes <= 20_000, ancestors.count < 64, !ancestors.contains(key) else {
                throw ModelPreviewError.invalidFile
            }
            let part = try loadPart(resolvedPath)
            guard let object = part.objects[placement.id] else { throw ModelPreviewError.invalidFile }
            let node = SCNNode()
            node.simdTransform = placement.transform
            if let cached = geometries[key] {
                node.geometry = cached
            } else if !object.vertices.isEmpty && !object.indices.isEmpty {
                let geometry = try ModelPreviewService.triangleGeometry(vertices: object.vertices, indices: object.indices, material: material)
                geometries[key] = geometry
                node.geometry = geometry
            }
            let descendants = ancestors.union([key])
            for child in object.components {
                node.addChildNode(try expand(child, in: resolvedPath, ancestors: descendants))
            }
            return node
        }

        let document = try loadPart(rootPath)
        let model = SCNNode()
        let build = SCNNode()
        build.eulerAngles.x = -.pi / 2
        model.addChildNode(build)
        for item in document.build {
            build.addChildNode(try expand(item, in: rootPath, ancestors: []))
        }
        guard !geometries.isEmpty else { throw ModelPreviewError.invalidFile }
        return model
    }

    private struct ObjectKey: Hashable {
        let path: String
        let id: Int
    }

    private struct Placement {
        let id: Int
        let path: String?
        let transform: simd_float4x4

        init?(_ attributes: [String: String]) {
            guard let value = attributes["objectid"], let id = Int(value) else { return nil }
            self.id = id
            path = attributes.first { $0.key.hasSuffix(":path") }.map { packagePath($0.value) }
            if let text = attributes["transform"] {
                let values = text.split(whereSeparator: \.isWhitespace).compactMap { Float($0) }
                guard values.count == 12, values.allSatisfy(\.isFinite) else { return nil }
                transform = simd_float4x4(columns: (
                    SIMD4(values[0], values[1], values[2], 0), SIMD4(values[3], values[4], values[5], 0),
                    SIMD4(values[6], values[7], values[8], 0), SIMD4(values[9], values[10], values[11], 1)
                ))
            } else {
                transform = matrix_identity_float4x4
            }
        }
    }

    private final class MeshObject {
        var vertices: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        var components: [Placement] = []
    }

    private final class PartParser: NSObject, XMLParserDelegate {
        var objects: [Int: MeshObject] = [:]
        var build: [Placement] = []
        var invalid = false
        private var current: MeshObject?
        private var insideBuild = false

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                    qualifiedName: String?, attributes: [String: String]) {
            switch localName(elementName) {
            case "object":
                guard let value = attributes["id"], let id = Int(value), objects[id] == nil else { return reject(parser) }
                let object = MeshObject()
                objects[id] = object
                current = object
            case "vertex":
                guard let current, let x = attributes["x"].flatMap(Float.init),
                      let y = attributes["y"].flatMap(Float.init), let z = attributes["z"].flatMap(Float.init),
                      x.isFinite, y.isFinite, z.isFinite else { return reject(parser) }
                current.vertices.append(SIMD3(x, y, z))
            case "triangle":
                guard let current, let a = attributes["v1"].flatMap(UInt32.init),
                      let b = attributes["v2"].flatMap(UInt32.init), let c = attributes["v3"].flatMap(UInt32.init) else { return reject(parser) }
                current.indices.append(a)
                current.indices.append(b)
                current.indices.append(c)
            case "component":
                guard let current, let placement = Placement(attributes) else { return reject(parser) }
                current.components.append(placement)
            case "build": insideBuild = true
            case "item" where insideBuild:
                guard let placement = Placement(attributes) else { return reject(parser) }
                build.append(placement)
            default: break
            }
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName: String?) {
            if localName(elementName) == "object" { current = nil }
            if localName(elementName) == "build" { insideBuild = false }
        }

        private func reject(_ parser: XMLParser) {
            invalid = true
            parser.abortParsing()
        }
    }

    private final class RelationshipParser: NSObject, XMLParserDelegate {
        var modelPath: String?

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                    qualifiedName: String?, attributes: [String: String]) {
            guard modelPath == nil, localName(elementName) == "Relationship",
                  attributes["Type"]?.hasSuffix("/3dmodel") == true,
                  attributes["TargetMode"] != "External", let target = attributes["Target"] else { return }
            modelPath = packagePath(target)
        }
    }

    private static func localName(_ name: String) -> String {
        name.split(separator: ":").last.map(String.init) ?? name
    }

    private static func packagePath(_ path: String) -> String {
        (path.removingPercentEncoding ?? path).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}
