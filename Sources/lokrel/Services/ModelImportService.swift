import Foundation

enum ModelImportService {
    struct Report: Sendable {
        var copied = 0
        var renamedFiles: [String] = []
        var renamed: Int { renamedFiles.count }
        var failures: [String] = []
    }

    static func copy(_ urls: [URL], to parent: URL) -> Report {
        let fm = FileManager.default
        var report = Report()
        var seen: Set<URL> = []
        for source in urls where seen.insert(source).inserted {
            var completed: [URL] = []
            var createdDirectory: URL?
            do {
                let sourceValues = try source.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                guard LibraryScanner.isModelExtension(source.pathExtension),
                      sourceValues.isRegularFile == true, sourceValues.isSymbolicLink != true else {
                    throw CocoaError(.fileReadUnsupportedScheme)
                }
                let dependencies = try objDependencies(for: source)
                let originalName = source.deletingPathExtension().lastPathComponent
                let reserved = Set(try fm.contentsOfDirectory(at: parent, includingPropertiesForKeys: nil)
                    .map { $0.deletingPathExtension().lastPathComponent.lowercased() })
                var stem = originalName
                var suffix = 2
                while reserved.contains(stem.lowercased()) {
                    stem = "\(originalName) (\(suffix))"
                    suffix += 1
                }
                let renamed = stem != originalName
                let base = source.deletingLastPathComponent().path
                let assetConflict = dependencies.contains {
                    fm.fileExists(atPath: parent.appendingPathComponent(String($0.path.dropFirst(base.count + 1))).path)
                }
                var target = parent
                if !dependencies.isEmpty && (renamed || assetConflict) {
                    target = parent.appendingPathComponent(stem, isDirectory: true)
                    try fm.createDirectory(at: target, withIntermediateDirectories: false)
                    createdDirectory = target
                }
                let destination = target.appendingPathComponent(stem).appendingPathExtension(source.pathExtension)
                let staging = target.appendingPathComponent(".lokrel-import-" + UUID().uuidString, isDirectory: true)
                try fm.createDirectory(at: staging, withIntermediateDirectories: false)
                defer { try? fm.removeItem(at: staging) }
                for file in dependencies + [source] {
                    let relative = file == source ? destination.lastPathComponent : String(file.path.dropFirst(base.count + 1))
                    let pending = staging.appendingPathComponent(relative)
                    let output = target.appendingPathComponent(relative)
                    try fm.createDirectory(at: pending.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try fm.copyItem(at: file, to: pending)
                    let outputDirectory = output.deletingLastPathComponent()
                    let canonicalOutput = outputDirectory.resolvingSymlinksInPath().path
                    guard canonicalOutput == target.path || canonicalOutput.hasPrefix(target.path + "/") else {
                        throw CocoaError(.fileWriteInvalidFileName)
                    }
                    try fm.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
                    try fm.moveItem(at: pending, to: output)
                    completed.append(output)
                }
                report.copied += 1
                if renamed || assetConflict {
                    let relativeDestination = String(destination.path.dropFirst(parent.path.count + 1))
                    report.renamedFiles.append("\(source.lastPathComponent) → \(relativeDestination)")
                }
            } catch {
                for file in completed.reversed() { try? fm.removeItem(at: file) }
                if let createdDirectory, (try? fm.contentsOfDirectory(atPath: createdDirectory.path))?.isEmpty == true {
                    try? fm.removeItem(at: createdDirectory)
                }
                report.failures.append("\(source.lastPathComponent) — \(error.localizedDescription)")
            }
        }
        return report
    }

    static func objDependencies(for source: URL) throws -> [URL] {
        guard source.pathExtension.lowercased() == "obj" else { return [] }
        let root = source.deletingLastPathComponent().standardizedFileURL
        let canonicalRoot = root.resolvingSymlinksInPath().path
        func resolve(_ value: String, relativeTo directory: URL) -> URL? {
            let path = value.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            guard !path.isEmpty, !path.hasPrefix("/") else { return nil }
            let url = directory.appendingPathComponent(path).standardizedFileURL
            guard url.path.hasPrefix(root.path + "/"),
                  url.resolvingSymlinksInPath().path.hasPrefix(canonicalRoot + "/"),
                  (try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])).map({
                      $0.isRegularFile == true && $0.isSymbolicLink != true
                  }) == true else { return nil }
            return url
        }
        func directive(_ line: Substring) -> (String, String)? {
            let parts = line.split(maxSplits: 1, whereSeparator: \.isWhitespace)
            guard parts.count == 2 else { return nil }
            return (String(parts[0]).lowercased(), String(parts[1]))
        }
        let obj = String(decoding: try Data(contentsOf: source, options: .mappedIfSafe), as: UTF8.self)
        var dependencies: [URL] = []
        for line in obj.split(whereSeparator: \.isNewline) {
            guard let (name, value) = directive(line), name == "mtllib" else { continue }
            let materials = resolve(value, relativeTo: root).map { [$0] }
                ?? value.split(whereSeparator: \.isWhitespace).compactMap { resolve(String($0), relativeTo: root) }
            for material in materials {
                dependencies.append(material)
                let text = String(decoding: try Data(contentsOf: material), as: UTF8.self)
                for entry in text.split(whereSeparator: \.isNewline) {
                    guard let (key, value) = directive(entry),
                          key.hasPrefix("map_") || ["bump", "disp", "decal", "norm", "refl"].contains(key) else { continue }
                    let words = value.split(whereSeparator: \.isWhitespace)
                    for index in words.indices {
                        if let texture = resolve(words[index...].joined(separator: " "), relativeTo: material.deletingLastPathComponent()) {
                            dependencies.append(texture)
                            break
                        }
                    }
                }
            }
        }
        var seen: Set<URL> = [source]
        return dependencies.filter { seen.insert($0).inserted }
    }
}
