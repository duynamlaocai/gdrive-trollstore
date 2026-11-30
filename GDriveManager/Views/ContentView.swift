import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var authService: GoogleAuthService
    @State private var files: [DriveFile] = []
    @State private var searchText = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedFile: DriveFile?

    private let driveService = GoogleDriveService()

    var body: some View {
        NavigationStack {
            Group {
                if authService.isAuthenticated {
                    fileListView
                } else {
                    loginView
                }
            }
            .navigationTitle("GDrive Access")
        }
    }

    private var loginView: some View {
        Form {
            Section("Cấu hình Google OAuth (iOS Client ID)") {
                TextField("xxxx.apps.googleusercontent.com", text: $authService.clientId)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Text("Tạo OAuth Client ID loại iOS trên Google Cloud Console và bật Google Drive API.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Button {
                    authService.signIn()
                } label: {
                    Label("Đăng nhập Google Drive", systemImage: "person.badge.key.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            if let err = authService.errorMessage {
                Section("Lỗi") {
                    Text(err)
                        .foregroundStyle(.red)
                        .font(.footnote)
                }
            }
        }
    }

    private var fileListView: some View {
        List {
            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.footnote)
            }

            ForEach(files) { file in
                Button {
                    selectedFile = file
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: file.iconName)
                            .foregroundStyle(file.isFolder ? .blue : .secondary)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text(file.shared == true ? "Đang chia sẻ" : "Riêng tư")
                                .font(.caption)
                                .foregroundStyle(file.shared == true ? .orange : .secondary)
                        }
                        Spacer()
                        Image(systemName: "person.2.badge.gearshape")
                            .foregroundStyle(.blue)
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "Tìm tệp hoặc thư mục")
        .onSubmit(of: .search) {
            Task { await loadFiles() }
        }
        .refreshable {
            await loadFiles()
        }
        .task {
            await loadFiles()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Đăng xuất", role: .destructive) {
                    authService.signOut()
                    files = []
                }
            }
        }
        .sheet(item: $selectedFile) { file in
            PermissionsView(file: file)
                .environmentObject(authService)
        }
        .overlay {
            if isLoading && files.isEmpty {
                ProgressView("Đang tải Drive...")
            }
        }
    }

    private func loadFiles() async {
        guard let token = authService.accessToken else { return }
        isLoading = true
        errorMessage = nil
        do {
            files = try await driveService.listFiles(accessToken: token, query: searchText)
        } catch DriveError.unauthorized {
            authService.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
