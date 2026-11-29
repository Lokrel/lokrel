import CoreGraphics
import Foundation
import ImageIO
import SceneKit
import UniformTypeIdentifiers

/// Renders the same white-model scene when a Metal device or snapshot is unavailable.
enum MeshThumbnailRenderer {
    private struct Face {
        let points: [CGPoint]
        let depth: Float
        let shade: CGFloat
    }

    static func png(for scene: SCNScene, width: Int, height: Int) throws -> Data {
        guard let cameraNode = scene.rootNode.childNode(withName: "camera", recursively: false),
              let camera = cameraNode.camera,
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw ModelPreviewError.couldNotRender
        }

        let direction = simd_normalize(cameraNode.simdPosition)
        let horizontal = simd_normalize(simd_cross(SIMD3<Float>(0, 1, 0), direction))
        let vertical = simd_cross(direction, horizontal)
        let scale = Float(min(width, height)) / Float(camera.orthographicScale)
        func project(_ vertex: SIMD3<Float>) -> CGPoint {
            CGPoint(x: CGFloat(simd_dot(vertex, horizontal) * scale) + CGFloat(width) / 2,
                    y: CGFloat(simd_dot(vertex, vertical) * scale) + CGFloat(height) / 2)
        }

        var faces: [Face] = []
        var limitReached = false
        scene.rootNode.enumerateChildNodes { node, stop in
            guard let geometry = node.geometry, let source = geometry.sources(for: .vertex).first,
                  source.usesFloatComponents, source.componentsPerVector >= 3, source.bytesPerComponent == 4 else { return }
            let world = node.simdWorldTransform
            let vertices: [SIMD3<Float>] = source.data.withUnsafeBytes { bytes in
                guard source.vectorCount > 0,
                      source.dataOffset + (source.vectorCount - 1) * source.dataStride + 12 <= bytes.count else { return [] }
                return (0..<source.vectorCount).map { index in
                    let offset = source.dataOffset + index * source.dataStride
                    let x = bytes.loadUnaligned(fromByteOffset: offset, as: Float.self)
                    let y = bytes.loadUnaligned(fromByteOffset: offset + 4, as: Float.self)
                    let z = bytes.loadUnaligned(fromByteOffset: offset + 8, as: Float.self)
                    let point = world * SIMD4(x, y, z, 1)
                    return SIMD3(point.x, point.y, point.z)
                }
            }

            for element in geometry.elements where element.primitiveType == .triangles {
                guard [1, 2, 4].contains(element.bytesPerIndex),
                      element.primitiveCount * 3 * element.bytesPerIndex <= element.data.count else { continue }
                guard faces.count + element.primitiveCount <= 160_000 else {
                    limitReached = true
                    stop.pointee = true
                    return
                }
                element.data.withUnsafeBytes { bytes in
                    func vertexIndex(_ index: Int) -> Int {
                        let offset = index * element.bytesPerIndex
                        switch element.bytesPerIndex {
                        case 1: return Int(bytes[offset])
                        case 2: return Int(bytes.loadUnaligned(fromByteOffset: offset, as: UInt16.self))
                        default: return Int(bytes.loadUnaligned(fromByteOffset: offset, as: UInt32.self))
                        }
                    }
                    for index in stride(from: 0, to: element.primitiveCount * 3, by: 3) {
                        let a = vertexIndex(index), b = vertexIndex(index + 1), c = vertexIndex(index + 2)
                        guard a < vertices.count, b < vertices.count, c < vertices.count else { continue }
                        let p = vertices[a], q = vertices[b], r = vertices[c]
                        let normal = simd_cross(q - p, r - p)
                        let length = simd_length_squared(normal)
                        guard length.isFinite && length > 0 else { continue }
                        let unitNormal = normal / sqrt(length)
                        let light = simd_normalize(direction + vertical - horizontal * 0.6)
                        let shade = CGFloat(0.42 + 0.49 * abs(simd_dot(light, unitNormal)))
                        faces.append(Face(points: [project(p), project(q), project(r)],
                                          depth: simd_dot((p + q + r) / 3, direction), shade: shade))
                    }
                }
            }
        }
        guard !faces.isEmpty, !limitReached else { throw ModelPreviewError.couldNotRender }
        context.setFillColor(gray: 0.94, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        for face in faces.sorted(by: { $0.depth < $1.depth }) {
            context.setFillColor(gray: face.shade, alpha: 1)
            context.addLines(between: face.points)
            context.closePath()
            context.fillPath()
        }
        let output = NSMutableData()
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(output, UTType.png.identifier as CFString, 1, nil) else {
            throw ModelPreviewError.couldNotRender
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw ModelPreviewError.couldNotRender }
        return output as Data
    }
}
