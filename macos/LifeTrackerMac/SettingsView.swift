import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: TrackerViewModel

    @State private var owner: String
    @State private var repo: String
    @State private var pat: String
    @State private var revealPat = false
    @State private var errorText: String?

    init(viewModel: TrackerViewModel) {
        self.viewModel = viewModel
        let saved = SharedStore.loadOwnerAndRepo()
        _owner = State(initialValue: saved.owner)
        _repo = State(initialValue: saved.repo)
        _pat = State(initialValue: KeychainHelper.loadPAT() ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sync Connection")
                        .font(.system(size: 14.5, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.linenText)
                    Text("PAT is stored securely in macOS Keychain")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Color.eucalyptusMuted)
                }
                Spacer()
                if viewModel.config != nil {
                    Button {
                        viewModel.showSettings = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.eucalyptusMuted)
                            .padding(6)
                            .background(Color.forestBg)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("GitHub Username")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.linenText.opacity(0.85))
                TextField("e.g. VarunMadhuraj", text: $owner)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.linenText)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8.5)
                    .background(Color.forestBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11)
                            .stroke(Color.borderSubtle, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 11))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Repository Name")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.linenText.opacity(0.85))
                TextField("e.g. life-tracker", text: $repo)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.linenText)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8.5)
                    .background(Color.forestBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11)
                            .stroke(Color.borderSubtle, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 11))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Personal Access Token (Contents: Read & Write)")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.linenText.opacity(0.85))
                HStack(spacing: 6) {
                    Group {
                        if revealPat {
                            TextField("github_pat_...", text: $pat)
                        } else {
                            SecureField("github_pat_...", text: $pat)
                        }
                    }
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.linenText)

                    Button {
                        revealPat.toggle()
                    } label: {
                        Image(systemName: revealPat ? "eye.slash" : "eye")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.eucalyptusMuted)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8.5)
                .background(Color.forestBg)
                .overlay(
                    RoundedRectangle(cornerRadius: 11)
                        .stroke(Color.borderSubtle, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 11))
            }

            if let errorText {
                Text(errorText)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Color.coralSoft)
            }

            HStack {
                if viewModel.config != nil {
                    Button("Disconnect") {
                        viewModel.clearSettings()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.eucalyptusMuted)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.forestBg)
                    .overlay(Capsule().stroke(Color.borderSubtle, lineWidth: 1))
                    .clipShape(Capsule())
                }

                Spacer()

                Button("Save & Sync") {
                    errorText = viewModel.saveSettings(owner: owner, repo: repo, pat: pat)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.forestBg)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.sageAccent)
                .clipShape(Capsule())
            }
            .padding(.top, 4)

            Spacer()
        }
        .padding(16)
        .background(Color.mossCard)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.borderSubtle, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
