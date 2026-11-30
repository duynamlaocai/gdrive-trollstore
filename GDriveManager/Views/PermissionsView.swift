import SwiftUI

struct PermissionsView: View {
    let file: DriveFile
    @EnvironmentObject private var authService: GoogleAuthService
    @Environment(\.dismiss) private var dismiss

    @State private var permissions: [DrivePermission] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    @State private var newEmail = ""
    @State private var newRole = "reader"

    private let driveService = GoogleDriveService()
    private let roles = ["reader", "commenter", "writer"]

    var body: some View {
        NavigationStack {
            List {
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.footnote)
                    }
                }

                Section("Thêm quyền truy cập theo Email") {
                    TextField("email@example.com", text: $newEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Picker("Vai trò", selection: $newRole) {
                        Text("Người xem (Viewer)").tag("reader")
                        Text("Nhận xét (Commenter)").tag("commenter")
                        Text("Chỉnh sửa (Editor)").tag("writer")
                    }

                    Button("Cấp quyền") {
                        Task { await grantEmailPermission() }
                    }
                    .disabled(newEmail.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                Section("Chia sẻ công khai (Link)") {
                    if let anyonePerm = permissions.first(where: { $0.type == "anyone" }) {
                        Button("Tắt chia sẻ công khai", role: .destructive) {
                            Task { await revoke(permission: anyonePerm) }
                        }
                    } else {
                        Button("Bật Anyone with link (Viewer)") {
                            Task { await enablePublicLink() }
                        }
                    }
                }

                Section("Danh sách quyền hiện tại") {
                    ForEach(permissions) { perm in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(perm.displayLabel)
                                    .font(.headline)
                                Spacer()
                                Text(perm.roleLabel)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if perm.role != "owner" {
                                HStack {
                                    Menu("Đổi quyền") {
                                        ForEach(roles, id: \.self) { role in
                                            Button(role) {
                                                Task { await update(permission: perm, role: role) }
                                            }
                                        }
                                    }
                                    .font(.caption)

                                    Spacer()

                                    Button("Thu hồi", role: .destructive) {
                                        Task { await revoke(permission: perm) }
                                    }
                                    .font(.caption)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle(file.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                }
            }
            .task {
                await loadPermissions()
            }
            .overlay {
                if isLoading {
                    ProgressView()
                }
            }
        }
    }

    private func loadPermissions() async {
        guard let token = authService.accessToken else { return }
        isLoading = true
        errorMessage = nil
        do {
            permissions = try await driveService.listPermissions(accessToken: token, fileId: file.id)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func grantEmailPermission() async {
        guard let token = authService.accessToken else { return }
        isLoading = true
        do {
            try await driveService.addPermission(
                accessToken: token,
                fileId: file.id,
                type: "user",
                role: newRole,
                email: newEmail.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            newEmail = ""
            await loadPermissions()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func enablePublicLink() async {
        guard let token = authService.accessToken else { return }
        isLoading = true
        do {
            try await driveService.addPermission(
                accessToken: token,
                fileId: file.id,
                type: "anyone",
                role: "reader",
                email: nil
            )
            await loadPermissions()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func update(permission: DrivePermission, role: String) async {
        guard let token = authService.accessToken else { return }
        isLoading = true
        do {
            try await driveService.updatePermission(
                accessToken: token,
                fileId: file.id,
                permissionId: permission.id,
                newRole: role
            )
            await loadPermissions()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    private func revoke(permission: DrivePermission) async {
        guard let token = authService.accessToken else { return }
        isLoading = true
        do {
            try await driveService.deletePermission(
                accessToken: token,
                fileId: file.id,
                permissionId: permission.id
            )
            await loadPermissions()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
