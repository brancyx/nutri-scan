import Foundation

enum SupabaseConfig {
    private static let rawURLString = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String ?? ""
    static let anonKey = Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String ?? ""

    static var urlString: String {
        let normalized = rawURLString
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\/", with: "/")
            .replacingOccurrences(of: "$()/$(/)", with: "//")

        if normalized.hasPrefix("https:/") && !normalized.hasPrefix("https://") {
            return "https://" + normalized.dropFirst("https:/".count)
        }

        if normalized.hasPrefix("http:/") && !normalized.hasPrefix("http://") {
            return "http://" + normalized.dropFirst("http:/".count)
        }

        return normalized
    }

    static var isConfigured: Bool {
        !urlString.isEmpty &&
        !anonKey.isEmpty &&
        !urlString.contains("$(") &&
        !anonKey.contains("$(") &&
        url != nil
    }

    static var url: URL? {
        guard let url = URL(string: urlString), let host = url.host, !host.isEmpty else {
            return nil
        }
        return url
    }
}
