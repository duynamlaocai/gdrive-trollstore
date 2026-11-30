import Foundation

enum DriveError: LocalizedError {
    case unauthorized
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại."
        case .apiError(let msg):
            return msg
        }
    }
}

final class GoogleDriveService {
    private let baseURL = "https://www.googleapis.com/drive/v3"

    func listFiles(accessToken: String, query: String? = nil) async throws -> [DriveFile] {
        var components = URLComponents(string: "\(baseURL)/files")!
        var q = "trashed = false"
        if let query, !query.trimmingCharacters(in: .whitespaces).isEmpty {
            let escaped = query.replacingOccurrences(of: "'", with: "\\'")
            q += " and name contains '\(escaped)'"
        }
        components.queryItems = [
            URLQueryItem(name: "pageSize", value: "50"),
            URLQueryItem(name: "fields", value: "files(id,name,mimeType,shared,modifiedTime,size,webViewLink),nextPageToken"),
            URLQueryItem(name: "orderBy", value: "folder,modifiedTime desc"),
            URLQueryItem(name: "q", value: q)
        ]

        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)
        let decoded = try JSONDecoder().decode(DriveFileListResponse.self, from: data)
        return decoded.files
    }

    func listPermissions(accessToken: String, fileId: String) async throws -> [DrivePermission] {
        var components = URLComponents(string: "\(baseURL)/files/\(fileId)/permissions")!
        components.queryItems = [
            URLQueryItem(name: "fields", value: "permissions(id,type,role,emailAddress,displayName,domain)")
        ]

        var request = URLRequest(url: components.url!)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)
        let decoded = try JSONDecoder().decode(DrivePermissionListResponse.self, from: data)
        return decoded.permissions
    }

    func addPermission(
        accessToken: String,
        fileId: String,
        type: String,
        role: String,
        email: String?
    ) async throws {
        var components = URLComponents(string: "\(baseURL)/files/\(fileId)/permissions")!
        components.queryItems = [
            URLQueryItem(name: "sendNotificationEmail", value: type == "user" ? "true" : "false")
        ]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload = CreatePermissionRequest(role: role, type: type, emailAddress: email)
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)
    }

    func updatePermission(
        accessToken: String,
        fileId: String,
        permissionId: String,
        newRole: String
    ) async throws {
        let url = URL(string: "\(baseURL)/files/\(fileId)/permissions/\(permissionId)")!
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        request.httpBody = try JSONEncoder().encode(UpdatePermissionRequest(role: newRole))

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)
    }

    func deletePermission(
        accessToken: String,
        fileId: String,
        permissionId: String
    ) async throws {
        let url = URL(string: "\(baseURL)/files/\(fileId)/permissions/\(permissionId)")!
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)
    }

    private func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else {
            throw DriveError.apiError("Phản hồi không hợp lệ.")
        }
        if http.statusCode == 401 {
            throw DriveError.unauthorized
        }
        guard (200...299).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw DriveError.apiError(msg)
        }
    }
}
