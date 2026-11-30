import Foundation

struct DriveFileListResponse: Codable {
    let files: [DriveFile]
    let nextPageToken: String?
}

struct DriveFile: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let mimeType: String
    let shared: Bool?
    let modifiedTime: String?
    let size: String?
    let webViewLink: String?

    var isFolder: Bool {
        mimeType == "application/vnd.google-apps.folder"
    }

    var iconName: String {
        if isFolder { return "folder.fill" }
        if mimeType.contains("image") { return "photo.fill" }
        if mimeType.contains("pdf") { return "doc.richtext.fill" }
        if mimeType.contains("spreadsheet") { return "tablecells.fill" }
        if mimeType.contains("document") { return "doc.text.fill" }
        return "doc.fill"
    }
}

struct DrivePermissionListResponse: Codable {
    let permissions: [DrivePermission]
}

struct DrivePermission: Codable, Identifiable, Hashable {
    let id: String
    let type: String        // "user", "group", "domain", "anyone"
    let role: String        // "owner", "organizer", "fileOrganizer", "writer", "commenter", "reader"
    let emailAddress: String?
    let displayName: String?
    let domain: String?

    var displayLabel: String {
        if type == "anyone" {
            return "Bất kỳ ai có đường liên kết (Anyone)"
        }
        return displayName ?? emailAddress ?? domain ?? id
    }

    var roleLabel: String {
        switch role {
        case "owner": return "Chủ sở hữu (Owner)"
        case "writer": return "Người chỉnh sửa (Editor)"
        case "commenter": return "Người nhận xét (Commenter)"
        case "reader": return "Người xem (Viewer)"
        default: return role
        }
    }
}

struct CreatePermissionRequest: Codable {
    let role: String
    let type: String
    let emailAddress: String?
}

struct UpdatePermissionRequest: Codable {
    let role: String
}
