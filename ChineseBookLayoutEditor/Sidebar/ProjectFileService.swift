import Foundation

enum ProjectFileError: LocalizedError, Equatable {
    case emptyName
    case invalidName(String)
    case unsupportedFileExtension(String)
    case outsideProjectRoot
    case protectedFile(String)
    case alreadyExists(String)
    case cannotMoveIntoSelf

    var errorDescription: String? {
        switch self {
        case .emptyName:
            return "Name cannot be empty."
        case .invalidName(let name):
            return "“\(name)” is not a valid file or folder name."
        case .unsupportedFileExtension(let ext):
            return "Unsupported file extension “.\(ext)”. Allowed extensions: .ctex, .md, .txt, .json."
        case .outsideProjectRoot:
            return "The target path must stay inside the current project folder."
        case .protectedFile(let name):
            return "“\(name)” is protected and cannot be modified or removed."
        case .alreadyExists(let name):
            return "An item named “\(name)” already exists in this location."
        case .cannotMoveIntoSelf:
            return "A folder cannot be moved into itself or one of its subfolders."
        }
    }
}

enum ProjectFileService {
    static let allowedNewFileExtensions: Set<String> = ["ctex", "md", "txt", "json"]

    static func canonicalURL(_ url: URL) -> URL {
        url.resolvingSymlinksInPath().standardizedFileURL
    }

    static func isSameOrDescendant(_ url: URL, of ancestor: URL) -> Bool {
        let targetPath = canonicalURL(url).path
        let ancestorPath = canonicalURL(ancestor).path
        if targetPath == ancestorPath {
            return true
        }
        let prefix = ancestorPath.hasSuffix("/") ? ancestorPath : ancestorPath + "/"
        return targetPath.hasPrefix(prefix)
    }

    static func isInsideProject(_ url: URL, projectRoot: URL) -> Bool {
        isSameOrDescendant(url, of: projectRoot)
    }

    static func isProtected(_ url: URL, projectRoot: URL) -> Bool {
        let canonicalItem = canonicalURL(url)
        let canonicalRoot = canonicalURL(projectRoot)
        let parent = canonicalItem.deletingLastPathComponent()
        return parent.path == canonicalRoot.path
            && canonicalItem.lastPathComponent.lowercased() == "project.json"
    }

    static func relativePath(of url: URL, from projectRoot: URL) -> String {
        let targetPath = canonicalURL(url).path
        let rootPath = canonicalURL(projectRoot).path
        if targetPath == rootPath {
            return ""
        }
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        if targetPath.hasPrefix(prefix) {
            return String(targetPath.dropFirst(prefix.count))
        }
        return url.lastPathComponent
    }

    static func displayRelativePath(of fileURL: URL?, from projectRoot: URL?) -> String? {
        guard let fileURL else { return nil }
        if let projectRoot {
            let rel = relativePath(of: fileURL, from: projectRoot)
            if !rel.isEmpty {
                return rel
            }
        }
        return fileURL.lastPathComponent
    }

    static func validateEntryName(_ rawName: String) throws -> String {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ProjectFileError.emptyName
        }
        if trimmed == "." || trimmed == ".."
            || trimmed.contains("/") || trimmed.contains("\\") || trimmed.contains(":") {
            throw ProjectFileError.invalidName(trimmed)
        }
        return trimmed
    }

    static func normalizedNewFileName(_ rawName: String) throws -> String {
        let validated = try validateEntryName(rawName)
        let nsName = validated as NSString
        let ext = nsName.pathExtension.lowercased()
        if ext.isEmpty {
            if validated.hasSuffix(".") {
                throw ProjectFileError.invalidName(validated)
            }
            return "\(validated).ctex"
        }
        guard allowedNewFileExtensions.contains(ext) else {
            throw ProjectFileError.unsupportedFileExtension(ext)
        }
        return validated
    }

    @discardableResult
    static func createFile(
        named rawName: String,
        in directoryURL: URL,
        projectRoot: URL,
        initialContent: String = ""
    ) throws -> URL {
        let name = try normalizedNewFileName(rawName)
        let canonicalDir = canonicalURL(directoryURL)
        guard isInsideProject(canonicalDir, projectRoot: projectRoot) else {
            throw ProjectFileError.outsideProjectRoot
        }

        let targetURL = canonicalDir.appendingPathComponent(name, isDirectory: false)
        guard isInsideProject(targetURL, projectRoot: projectRoot) else {
            throw ProjectFileError.outsideProjectRoot
        }
        guard !FileManager.default.fileExists(atPath: targetURL.path) else {
            throw ProjectFileError.alreadyExists(name)
        }

        guard let data = initialContent.data(using: .utf8) else {
            throw CocoaError(.fileWriteInapplicableStringEncoding)
        }
        try data.write(to: targetURL, options: .atomic)
        return targetURL
    }

    @discardableResult
    static func createFolder(
        named rawName: String,
        in directoryURL: URL,
        projectRoot: URL
    ) throws -> URL {
        let name = try validateEntryName(rawName)
        let canonicalDir = canonicalURL(directoryURL)
        guard isInsideProject(canonicalDir, projectRoot: projectRoot) else {
            throw ProjectFileError.outsideProjectRoot
        }

        let targetURL = canonicalDir.appendingPathComponent(name, isDirectory: true)
        guard isInsideProject(targetURL, projectRoot: projectRoot) else {
            throw ProjectFileError.outsideProjectRoot
        }
        guard !FileManager.default.fileExists(atPath: targetURL.path) else {
            throw ProjectFileError.alreadyExists(name)
        }

        try FileManager.default.createDirectory(at: targetURL, withIntermediateDirectories: false)
        return targetURL
    }

    @discardableResult
    static func createUntitledFile(
        in directoryURL: URL,
        projectRoot: URL,
        initialContent: String = ""
    ) throws -> URL {
        let canonicalDir = canonicalURL(directoryURL)
        guard isInsideProject(canonicalDir, projectRoot: projectRoot) else {
            throw ProjectFileError.outsideProjectRoot
        }

        var index = 1
        while true {
            let name = index == 1 ? "untitled.ctex" : "untitled \(index).ctex"
            let candidate = canonicalDir.appendingPathComponent(name, isDirectory: false)
            if !FileManager.default.fileExists(atPath: candidate.path) {
                return try createFile(
                    named: name,
                    in: canonicalDir,
                    projectRoot: projectRoot,
                    initialContent: initialContent
                )
            }
            index += 1
        }
    }

    @discardableResult
    static func createUntitledFolder(
        in directoryURL: URL,
        projectRoot: URL
    ) throws -> URL {
        let canonicalDir = canonicalURL(directoryURL)
        guard isInsideProject(canonicalDir, projectRoot: projectRoot) else {
            throw ProjectFileError.outsideProjectRoot
        }

        var index = 1
        while true {
            let name = index == 1 ? "untitled" : "untitled \(index)"
            let candidate = canonicalDir.appendingPathComponent(name, isDirectory: true)
            if !FileManager.default.fileExists(atPath: candidate.path) {
                return try createFolder(
                    named: name,
                    in: canonicalDir,
                    projectRoot: projectRoot
                )
            }
            index += 1
        }
    }

    @discardableResult
    static func rename(
        itemAt url: URL,
        to rawName: String,
        projectRoot: URL
    ) throws -> URL {
        let canonicalSource = canonicalURL(url)
        guard isInsideProject(canonicalSource, projectRoot: projectRoot),
              canonicalSource.path != canonicalURL(projectRoot).path else {
            throw ProjectFileError.outsideProjectRoot
        }
        guard !isProtected(canonicalSource, projectRoot: projectRoot) else {
            throw ProjectFileError.protectedFile(canonicalSource.lastPathComponent)
        }

        let name = try validateEntryName(rawName)
        let parentDir = canonicalSource.deletingLastPathComponent()
        let isDir = (try? canonicalSource.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        let targetURL = parentDir.appendingPathComponent(name, isDirectory: isDir)

        if canonicalSource.lastPathComponent == name {
            return canonicalSource
        }

        let isCaseOnlyRename = canonicalSource.lastPathComponent.lowercased() == name.lowercased()
        if !isCaseOnlyRename && FileManager.default.fileExists(atPath: targetURL.path) {
            throw ProjectFileError.alreadyExists(name)
        }

        try FileManager.default.moveItem(at: canonicalSource, to: targetURL)
        return targetURL
    }

    @discardableResult
    static func move(
        itemAt url: URL,
        toDirectory directoryURL: URL,
        projectRoot: URL
    ) throws -> URL {
        let canonicalSource = canonicalURL(url)
        let canonicalDestDir = canonicalURL(directoryURL)

        guard isInsideProject(canonicalSource, projectRoot: projectRoot),
              canonicalSource.path != canonicalURL(projectRoot).path,
              isInsideProject(canonicalDestDir, projectRoot: projectRoot) else {
            throw ProjectFileError.outsideProjectRoot
        }
        guard !isProtected(canonicalSource, projectRoot: projectRoot) else {
            throw ProjectFileError.protectedFile(canonicalSource.lastPathComponent)
        }
        guard !isSameOrDescendant(canonicalDestDir, of: canonicalSource) else {
            throw ProjectFileError.cannotMoveIntoSelf
        }

        if canonicalSource.deletingLastPathComponent().path == canonicalDestDir.path {
            return canonicalSource
        }

        let isDir = (try? canonicalSource.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        let targetURL = canonicalDestDir.appendingPathComponent(canonicalSource.lastPathComponent, isDirectory: isDir)
        guard !FileManager.default.fileExists(atPath: targetURL.path) else {
            throw ProjectFileError.alreadyExists(canonicalSource.lastPathComponent)
        }

        try FileManager.default.moveItem(at: canonicalSource, to: targetURL)
        return targetURL
    }

    @discardableResult
    static func duplicate(
        itemAt url: URL,
        projectRoot: URL
    ) throws -> URL {
        let canonicalSource = canonicalURL(url)
        guard isInsideProject(canonicalSource, projectRoot: projectRoot),
              canonicalSource.path != canonicalURL(projectRoot).path else {
            throw ProjectFileError.outsideProjectRoot
        }

        let isDir = (try? canonicalSource.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        let parentDir = canonicalSource.deletingLastPathComponent()
        let name = canonicalSource.lastPathComponent

        let stem: String
        let suffix: String
        if !isDir, let dotRange = name.range(of: ".", options: .backwards), dotRange.lowerBound > name.startIndex {
            stem = String(name[..<dotRange.lowerBound])
            suffix = String(name[dotRange.lowerBound...])
        } else {
            stem = name
            suffix = ""
        }

        var copyIndex = 1
        var candidateURL: URL
        while true {
            let candidateName = copyIndex == 1
                ? "\(stem) copy\(suffix)"
                : "\(stem) copy \(copyIndex)\(suffix)"
            let candidate = parentDir.appendingPathComponent(candidateName, isDirectory: isDir)
            if !FileManager.default.fileExists(atPath: candidate.path) {
                candidateURL = candidate
                break
            }
            copyIndex += 1
        }

        try FileManager.default.copyItem(at: canonicalSource, to: candidateURL)
        return candidateURL
    }

    @discardableResult
    static func trash(itemAt url: URL, projectRoot: URL) throws -> URL? {
        let canonicalSource = canonicalURL(url)
        guard isInsideProject(canonicalSource, projectRoot: projectRoot),
              canonicalSource.path != canonicalURL(projectRoot).path else {
            throw ProjectFileError.outsideProjectRoot
        }
        guard !isProtected(canonicalSource, projectRoot: projectRoot) else {
            throw ProjectFileError.protectedFile(canonicalSource.lastPathComponent)
        }

        var resultingURL: NSURL?
        try FileManager.default.trashItem(at: canonicalSource, resultingItemURL: &resultingURL)
        return resultingURL as URL?
    }

    static func destinationDirectories(for itemURL: URL, in projectRoot: URL) -> [URL] {
        let canonicalRoot = canonicalURL(projectRoot)
        let canonicalItem = canonicalURL(itemURL)
        var results: [URL] = [canonicalRoot]
        var visited: Set<URL> = [canonicalRoot]

        func collect(in dir: URL) {
            guard let entries = try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            ) else {
                return
            }
            let subdirs = entries
                .filter { entry in
                    guard let values = try? entry.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else {
                        return false
                    }
                    return values.isSymbolicLink != true && values.isDirectory == true
                }
                .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
            for subdir in subdirs {
                let canonicalSubdir = canonicalURL(subdir)
                guard isInsideProject(canonicalSubdir, projectRoot: canonicalRoot) else {
                    continue
                }
                if isSameOrDescendant(canonicalSubdir, of: canonicalItem) {
                    continue
                }
                guard visited.insert(canonicalSubdir).inserted else {
                    continue
                }
                results.append(canonicalSubdir)
                collect(in: canonicalSubdir)
            }
        }

        collect(in: canonicalRoot)
        return results
    }

    static func rewrittenURL(_ url: URL, movingFrom oldURL: URL, to newURL: URL) -> URL? {
        let canonicalTarget = canonicalURL(url)
        let canonicalOld = canonicalURL(oldURL)
        let canonicalNew = canonicalURL(newURL)

        if canonicalTarget.path == canonicalOld.path {
            return canonicalNew
        }
        let prefix = canonicalOld.path.hasSuffix("/") ? canonicalOld.path : canonicalOld.path + "/"
        guard canonicalTarget.path.hasPrefix(prefix) else {
            return nil
        }
        let relativeSuffix = String(canonicalTarget.path.dropFirst(prefix.count))
        return canonicalNew.appendingPathComponent(relativeSuffix, isDirectory: canonicalTarget.hasDirectoryPath)
    }
}
