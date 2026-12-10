import Foundation

struct EditorBuffer: Identifiable, Hashable, Sendable {
    let id: UUID
    var url: URL
    var content: String
    var savedContent: String

    init(
        id: UUID = UUID(),
        url: URL,
        content: String,
        savedContent: String? = nil
    ) {
        self.id = id
        self.url = url
        self.content = content
        self.savedContent = savedContent ?? content
    }

    var canonicalURL: URL {
        ProjectFileService.canonicalURL(url)
    }

    var isDirty: Bool {
        content != savedContent
    }

    var fileName: String {
        url.lastPathComponent
    }

    static func relativePath(for url: URL, projectRoot: URL?) -> String {
        ProjectFileService.displayRelativePath(of: url, from: projectRoot) ?? url.lastPathComponent
    }

    /// Returns disambiguated tab labels when multiple open buffers share a filename.
    static func displayTitles(for buffers: [EditorBuffer], projectRoot: URL?) -> [UUID: String] {
        var countsByName: [String: Int] = [:]
        for buffer in buffers {
            countsByName[buffer.fileName, default: 0] += 1
        }

        var result: [UUID: String] = [:]
        result.reserveCapacity(buffers.count)
        for buffer in buffers {
            if (countsByName[buffer.fileName] ?? 0) > 1 {
                let rel = relativePath(for: buffer.url, projectRoot: projectRoot)
                if rel != buffer.fileName {
                    result[buffer.id] = rel
                } else {
                    let parent = buffer.url.deletingLastPathComponent().lastPathComponent
                    result[buffer.id] = parent.isEmpty ? buffer.fileName : "\(parent)/\(buffer.fileName)"
                }
            } else {
                result[buffer.id] = buffer.fileName
            }
        }
        return result
    }

    /// Chooses the next active buffer ID after closing `closingIDs`.
    static func nextActiveID(
        afterClosing closingIDs: Set<UUID>,
        in buffers: [EditorBuffer],
        currentActiveID: UUID?
    ) -> UUID? {
        if let currentActiveID, !closingIDs.contains(currentActiveID),
           buffers.contains(where: { $0.id == currentActiveID }) {
            return currentActiveID
        }

        guard let currentActiveID,
              let activeIndex = buffers.firstIndex(where: { $0.id == currentActiveID }) else {
            return buffers.first(where: { !closingIDs.contains($0.id) })?.id
        }

        if activeIndex + 1 < buffers.count {
            for idx in (activeIndex + 1)..<buffers.count where !closingIDs.contains(buffers[idx].id) {
                return buffers[idx].id
            }
        }
        if activeIndex > 0 {
            for idx in stride(from: activeIndex - 1, through: 0, by: -1) where !closingIDs.contains(buffers[idx].id) {
                return buffers[idx].id
            }
        }
        return nil
    }
}
