import Foundation

enum GitHubClientError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(Int, String)
    case decodingError

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid GitHub repository URL."
        case .invalidResponse:
            return "Invalid response from GitHub."
        case .httpError(let code, let message):
            return "GitHub \(code): \(message)"
        case .decodingError:
            return "Failed to decode tracker.json."
        }
    }
}

private struct GitHubContentsGetResponse: Decodable {
    let sha: String?
    let size: Int?
    let content: String?
    let message: String?
}

private struct GitHubContentsPutBody: Encodable {
    let message: String
    let content: String
    let sha: String?
}

private struct GitHubContentsPutResponse: Decodable {
    struct ContentMeta: Decodable {
        let sha: String?
    }
    let content: ContentMeta?
    let message: String?
}

private struct GitHubErrorPayload: Decodable {
    let message: String?
}

enum GitHubClient {
    struct FetchResult: Sendable {
        let data: TrackerData
        let sha: String?
        let wasMissingOrEmpty: Bool
    }

    private static func contentsURL(for config: GitHubConfig) throws -> URL {
        let owner = config.owner.trimmingCharacters(in: .whitespacesAndNewlines)
        let repo = config.repo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let encodedOwner = owner.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let encodedRepo = repo.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://api.github.com/repos/\(encodedOwner)/\(encodedRepo)/contents/tracker.json") else {
            throw GitHubClientError.invalidURL
        }
        return url
    }

    private static func makeRequest(url: URL, method: String, pat: String) -> URLRequest {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 20)
        req.httpMethod = method
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("Bearer \(pat.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")
        req.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        return req
    }

    static func fetchTracker(config: GitHubConfig) async throws -> FetchResult {
        let url = try contentsURL(for: config)
        let req = makeRequest(url: url, method: "GET", pat: config.pat)
        let (data, response) = try await URLSession.shared.data(for: req)

        guard let http = response as? HTTPURLResponse else {
            throw GitHubClientError.invalidResponse
        }

        if http.statusCode == 404 {
            let reset = ResetRules.applyAutoResets(to: .initial).data
            return FetchResult(data: reset, sha: nil, wasMissingOrEmpty: true)
        }

        guard (200...299).contains(http.statusCode) else {
            let errPayload = try? JSONDecoder().decode(GitHubErrorPayload.self, from: data)
            throw GitHubClientError.httpError(http.statusCode, errPayload?.message ?? "GET failed")
        }

        let payload = try JSONDecoder().decode(GitHubContentsGetResponse.self, from: data)
        let cleanedBase64 = (payload.content ?? "").replacingOccurrences(of: "\n", with: "").replacingOccurrences(of: "\r", with: "")
        guard !cleanedBase64.isEmpty,
              let decodedData = Data(base64Encoded: cleanedBase64),
              let rawText = String(data: decodedData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawText.isEmpty else {
            if (payload.size ?? 0) > 0 {
                throw GitHubClientError.decodingError
            }
            let reset = ResetRules.applyAutoResets(to: .initial).data
            return FetchResult(data: reset, sha: payload.sha, wasMissingOrEmpty: true)
        }

        guard let jsonData = rawText.data(using: .utf8),
              let tracker = try? JSONDecoder().decode(TrackerData.self, from: jsonData) else {
            throw GitHubClientError.decodingError
        }

        return FetchResult(data: tracker, sha: payload.sha, wasMissingOrEmpty: false)
    }

    static func commitTracker(
        config: GitHubConfig,
        data tracker: TrackerData,
        sha: String?,
        commitMessage: String? = nil
    ) async throws -> String {
        let url = try contentsURL(for: config)
        var req = makeRequest(url: url, method: "PUT", pat: config.pat)
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        var jsonData = try encoder.encode(tracker)
        jsonData.append(0x0A)

        let body = GitHubContentsPutBody(
            message: commitMessage ?? "chore: update tracker (\(ResetRules.formatCommitTimestamp()))",
            content: jsonData.base64EncodedString(),
            sha: sha
        )
        req.httpBody = try JSONEncoder().encode(body)

        let (respData, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw GitHubClientError.invalidResponse
        }

        guard (200...299).contains(http.statusCode) else {
            let errPayload = try? JSONDecoder().decode(GitHubErrorPayload.self, from: respData)
            throw GitHubClientError.httpError(http.statusCode, errPayload?.message ?? "PUT failed")
        }

        let putResp = try JSONDecoder().decode(GitHubContentsPutResponse.self, from: respData)
        return putResp.content?.sha ?? sha ?? ""
    }

    static func syncWithLatestSha(
        config: GitHubConfig,
        fallbackData: TrackerData,
        pendingToggles: [String: PendingHabitToggle],
        commitMessage: String? = nil
    ) async throws -> (data: TrackerData, sha: String) {
        var attempt = 0
        while attempt < 2 {
            attempt += 1
            let remote = try await fetchTracker(config: config)
            if remote.wasMissingOrEmpty && remote.sha != nil {
                throw GitHubClientError.decodingError
            }
            let base = remote.wasMissingOrEmpty ? fallbackData : remote.data
            var merged = ResetRules.applyAutoResets(to: base).data

            for (_, toggle) in pendingToggles {
                var list = merged.habits[toggle.category]
                if let idx = list.firstIndex(where: { $0.id == toggle.id }) {
                    list[idx].done = toggle.done
                    merged.habits[toggle.category] = list
                }
            }

            do {
                let newSha = try await commitTracker(
                    config: config,
                    data: merged,
                    sha: remote.sha,
                    commitMessage: commitMessage
                )
                return (merged, newSha)
            } catch GitHubClientError.httpError(409, _) where attempt < 2 {
                continue
            }
        }
        throw GitHubClientError.httpError(409, "Conflict persisted while updating tracker.json")
    }
}
