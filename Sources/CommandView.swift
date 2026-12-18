import SwiftUI

struct CommandView: View {
    @EnvironmentObject var store: Store
    @State private var cmd = ""
    @State private var output = ""
    @State private var running = false
    @State private var code: Int?
    @State private var runId: String?

    private let presets = ["codex ", "dsh ", "git status"]

    var body: some View {
        VStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(presets, id: \.self) { p in
                        Button {
                            cmd = p
                        } label: {
                            Text(p.trimmingCharacters(in: .whitespaces))
                                .font(.system(size: 13))
                                .foregroundColor(Theme.tx)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Theme.s2)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("输入命令", text: $cmd)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 15))
                    .padding(12)
                    .background(Theme.s1)
                    .foregroundColor(Theme.tx)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                    .onSubmit { if !running { run() } }

                Button {
                    if running { stop() } else { run() }
                } label: {
                    Text(running ? "停止" : "运行")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(running ? Theme.tx : Theme.ink)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(running ? Theme.s2 : Theme.ac)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            VStack(spacing: 0) {
                HStack {
                    Text("输出")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.mu)
                    Spacer()
                    Text(statusText)
                        .font(.system(size: 12))
                        .foregroundColor(Theme.mu)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                Divider().background(Theme.line)

                ScrollView {
                    Text(output.isEmpty ? "等待输出…" : output)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(output.isEmpty ? Color(hex: 0x3F4759) : Color(hex: 0xC8D3E4))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .textSelection(.enabled)
                }
            }
            .background(Color(hex: 0x060709))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .background(Theme.bg.ignoresSafeArea())
    }

    private var statusText: String {
        if running { return "运行中…" }
        if let c = code { return c == 0 ? "完成" : "退出 \(c)" }
        return ""
    }

    private func run() {
        let line = cmd.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty, !running else { return }
        output = ""
        code = nil
        running = true

        Task {
            do {
                let r = try await API.shared.post(RunStart.self, "/api/run", ["cmd": line])
                runId = r.id
                var since = 0
                while true {
                    try await Task.sleep(nanoseconds: 350_000_000)
                    if !running { break }
                    let st = try await API.shared.decode(
                        RunState.self,
                        "/api/run/\(r.id)?since=\(since)"
                    )
                    output += st.out
                    since = st.len
                    if st.done {
                        code = st.code
                        running = false
                        break
                    }
                }
            } catch {
                output += (output.isEmpty ? "" : "\n") + "[错误] " + error.localizedDescription
                running = false
            }
        }
    }

    private func stop() {
        guard let id = runId else { return }
        Task {
            _ = try? await API.shared.raw("/api/run/\(id)/kill", method: "POST")
        }
        running = false
    }
}
