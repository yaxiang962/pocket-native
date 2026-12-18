import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct TransferView: View {
    @EnvironmentObject var store: Store
    @State private var sub = 0
    @State private var draft = ""
    @State private var sending = false
    @State private var showPicker = false
    @State private var uploading = false
    @State private var toast: String?

    var body: some View {
        VStack(spacing: 12) {
            Picker("", selection: $sub) {
                Text("文字").tag(0)
                Text("文件").tag(1)
            }
            .pickerStyle(.segmented)

            if sub == 0 {
                textPane
            } else {
                filePane
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .background(Theme.bg.ignoresSafeArea())
        .overlay(alignment: .bottom) { toastView }
        .onAppear {
            Task {
                await store.loadClips()
                await store.loadFiles()
            }
        }
        .fileImporter(
            isPresented: $showPicker,
            allowedContentTypes: [.item],
            allowsMultipleSelection: true
        ) { result in
            handlePick(result)
        }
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

    private var textPane: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .topLeading) {
                if draft.isEmpty {
                    Text("粘贴要传到电脑的文字")
                        .font(.system(size: 15))
                        .foregroundColor(Color(hex: 0x5B6377))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 16)
                }
                TextEditor(text: $draft)
                    .scrollContentBackground(.hidden)
                    .font(.system(size: 15))
                    .foregroundColor(Theme.tx)
                    .padding(8)
            }
            .frame(height: 96)
            .background(Theme.s1)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))

            Button {
                send()
            } label: {
                Text(sending ? "发送中…" : "发送到电脑")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Theme.ac)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(sending)

            HStack {
                Text("最近 · 点一下复制")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.mu)
                Spacer()
            }
            .padding(.top, 6)

            ScrollView {
                LazyVStack(spacing: 10) {
                    if store.clips.isEmpty {
                        Text("还没有内容")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.mu)
                            .padding(.top, 28)
                    }
                    ForEach(store.clips) { c in
                        clipRow(c)
                    }
                }
            }
        }
    }

    private func clipRow(_ c: Clip) -> some View {
        Button {
            UIPasteboard.general.string = c.text
            flash("已复制")
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(c.text)
                    .font(.system(size: 14))
                    .foregroundColor(Theme.tx)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 8) {
                    Text(fmtTime(c.at))
                    Text(c.from == "pc" ? "电脑" : "手机")
                    Spacer()
                }
                .font(.system(size: 12))
                .foregroundColor(Theme.mu)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.s1)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                Task { await store.deleteClip(c.id) }
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private var filePane: some View {
        VStack(spacing: 10) {
            Button {
                showPicker = true
            } label: {
                Text(uploading ? "上传中…" : "选择文件上传")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Theme.ac)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(uploading)

            HStack {
                Text("电脑上的文件")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.mu)
                Spacer()
            }
            .padding(.top, 6)

            ScrollView {
                LazyVStack(spacing: 10) {
                    if store.files.isEmpty {
                        Text("还没有文件")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.mu)
                            .padding(.top, 28)
                    }
                    ForEach(store.files) { f in
                        fileRow(f)
                    }
                }
            }
        }
    }

    private func fileRow(_ f: RemoteFile) -> some View {
        Button {
            if let u = API.shared.downloadURL(name: f.name) {
                UIApplication.shared.open(u)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(f.name)
                    .font(.system(size: 14))
                    .foregroundColor(Theme.tx)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text("\(fmtSize(f.size)) · \(fmtTime(f.at))")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.mu)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.s1)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                Task { await store.deleteFile(f.name) }
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private func send() {
        let t = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        sending = true
        Task {
            do {
                try await store.sendClip(t)
                draft = ""
                flash("已发送")
            } catch {
                flash(error.localizedDescription)
            }
            sending = false
        }
    }

    private func handlePick(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, !urls.isEmpty else { return }
        uploading = true
        Task {
            var ok = 0
            for u in urls {
                let got = u.startAccessingSecurityScopedResource()
                defer {
                    if got { u.stopAccessingSecurityScopedResource() }
                }
                if let d = try? Data(contentsOf: u) {
                    do {
                        try await store.uploadFile(name: u.lastPathComponent, data: d)
                        ok += 1
                    } catch {
                        flash(error.localizedDescription)
                    }
                }
            }
            uploading = false
            if ok > 0 {
                flash("已上传 \(ok) 个")
            }
        }
    }

    private func fmtTime(_ ts: Double) -> String {
        let d = Date(timeIntervalSince1970: ts / 1000)
        let f = DateFormatter()
        if Calendar.current.isDateInToday(d) {
            f.dateFormat = "今天 HH:mm"
        } else {
            f.dateFormat = "M月d日 HH:mm"
        }
        return f.string(from: d)
    }

    private func fmtSize(_ n: Int) -> String {
        if n < 1024 { return "\(n) B" }
        if n < 1048576 { return String(format: "%.1f KB", Double(n) / 1024) }
        return String(format: "%.1f MB", Double(n) / 1048576)
    }
}
