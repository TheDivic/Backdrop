import Foundation

/// Remembers the chosen video across launches as a security-scoped bookmark in UserDefaults.
/// A bookmark (unlike a path) keeps working if the file is moved or renamed.
enum VideoBookmark {
    private static let key = "videoBookmark"

    static func save(_ url: URL) {
        do {
            let data = try url.bookmarkData(options: .withSecurityScope,
                                            includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(data, forKey: key)
        } catch {
            NSLog("Backdrop: could not save bookmark: \(error)")
        }
    }

    /// Returns the saved video's URL, or nil if none is saved or the file is gone.
    /// The caller must balance the started security scope with stopAccessingSecurityScopedResource().
    static func restore() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        do {
            var isStale = false
            let url = try URL(resolvingBookmarkData: data, options: .withSecurityScope,
                              relativeTo: nil, bookmarkDataIsStale: &isStale)
            _ = url.startAccessingSecurityScopedResource()
            if isStale { save(url) }   // file moved: refresh the bookmark
            return url
        } catch {
            NSLog("Backdrop: saved video is no longer available: \(error)")
            UserDefaults.standard.removeObject(forKey: key)
            return nil
        }
    }
}
