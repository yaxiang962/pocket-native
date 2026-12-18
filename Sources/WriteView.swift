import SwiftUI
import UIKit

struct WriteView: View {
    @EnvironmentObject var store: Store
    @State private var tpl = 0
    @State private var input = ""
    @State private var extra = ""
    @State private var result = ""
    @State private var busy = false
    @State private var toast: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(0..<WRITE_TEMPLATES.count, id: \.self) { i in
                            let on = i == tpl
                            Button {
                                tpl = i
                            } label: {
                                Text(WRITE_TEMPLATES[i].name)
                                    .font(.system(size: 13))
                                    .foregroundColor(on ? Theme.ac : Theme.tx)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(on ? Theme.ac.opacity(0.1) : Theme.s2)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(on ? Theme.ac : Theme.line, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                ZStack(alignment: .topLeading) {
                    if input.isEmpty {
                        Text("把想说的话原样粘进来，乱一点没关系")
                            .font(.system(size: 15))
                            .foregroundColor(Color(hex: 0x5B6377))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 16)
                    }
                    TextEditor(text: $input)
                        .scrollContentBackground(.hidden)
                        .font(.system(size: 15))
                        .foregroundColor(Theme.tx)
                        .padding(8)
                }
                .frame(height: 140)
                .background(Theme.s1)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))

                TextField("额外要求（可选），比如：语气硬一点 / 80 字以内", text: $extra)
                    .font(.system(size: 15))
                    .padding(12)
                    .background(Theme.s1)
                    .foregroundColor(Theme.tx)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))

                if !store.aiReady {
                    HStack {
                        Text("还没配置 AI 接口，在电脑的 data/config.json 里填好就能用")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.mu)
                        Spacer()
                    }
                }

                Button {
                    generate()
                } label: {
                    Text(busy ? "生成中…" : "生成")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Theme.ac)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(busy)

                if !result.isEmpty {
                    TextEditor(text: .constant(result))
                        .scrollContentBackground(.hidden)
                        .font(.system(size: 15))
                        .foregroundColor(Theme.tx)
                        .padding(8)
                        .frame(height: 170)
                        .background(Color(hex: 0x0D0F14))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))

                    Button {
                        UIPasteboard.general.string = result
                        flash("已复制")
                    } label: {
                        Text("复制")
                            .font(.system(size: 15))
                            .foregroundColor(Theme.tx)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Theme.s2)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .background(Theme.bg.ignoresSafeArea())
        .overlay(alignment: .bottom) { toastView }
    }

    @ViewBuilder private var toastView: some View {
        if let t = toast {
            Text(t)
                .font(.system(size: 13))
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Color(hex: 0x232936))
                .foregroundColor(Theme.tx)
                .clipShape(Capsule())
                .padding(.bottom, 14)
                .transition(.opacity)
        }
    }

    private func flash(_ msg: String) {
        withAnimation { toast = msg }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            if toast == msg {
                withAnimation { toast = nil }
            }
        }
    }

    private func generate() {
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            flash("先粘贴内容")
            return
        }
        busy = true
        Task {
            do {
                let t = WRITE_TEMPLATES[tpl]
                let ex = extra.trimmingCharacters(in: .whitespacesAndNewlines)
                let sys: String
                if t.sys.isEmpty {
                    sys = "你是职场写作助手。把用户的话改写成发给领导的消息，简洁得体。"
                        + (ex.isEmpty ? "" : "额外要求：" + ex)
                } else {
                    sys = t.sys
                }
                let user = raw + (ex.isEmpty ? "" : "\n\n额外要求：" + ex)
                let r = try await API.shared.post(
                    AIResp.self,
                    "/api/ai",
                    ["messages": [
                        ["role": "system", "content": sys],
                        ["role": "user", "content": user]
                    ]]
                )
                result = r.text
            } catch {
                result = "生成失败：" + error.localizedDescription
            }
            busy = false
        }
    }
}
