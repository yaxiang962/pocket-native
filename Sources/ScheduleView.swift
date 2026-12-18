import SwiftUI

struct DayKey: Identifiable {
    let id: String
}

struct ScheduleView: View {
    @EnvironmentObject var store: Store
    @State private var month: Date = Date()
    @State private var editing: DayKey?
    @State private var showSettings = false

    private let wd = ["日", "一", "二", "三", "四", "五", "六"]

    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.firstWeekday = 2
        return c
    }

    private var comps: DateComponents {
        cal.dateComponents([.year, .month], from: month)
    }
    private var year: Int { comps.year ?? 2026 }
    private var mon: Int { comps.month ?? 1 }

    private var daysInMonth: Int {
        cal.range(of: .day, in: .month, for: month)?.count ?? 30
    }

    private var offset: Int {
        let first = cal.date(from: comps) ?? month
        let w = cal.component(.weekday, from: first)
        return (w + 5) % 7
    }

    static func key(_ d: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private var todayKey: String { Self.key(Date()) }

    private var tomorrowKey: String {
        let t = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        return Self.key(t)
    }

    private var todayLabel: String {
        let c = Calendar(identifier: .gregorian).dateComponents([.month, .day, .weekday], from: Date())
        return "\(c.month ?? 0)月\(c.day ?? 0)日 周\(wd[(c.weekday ?? 1) - 1])"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                summary
                monthBar
                grid
                Text("点任意一天设置班次")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.mu)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .background(Theme.bg.ignoresSafeArea())
        .sheet(item: $editing) { dk in
            DayEditor(key: dk.id).environmentObject(store)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    private var summary: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("今天 · \(todayLabel)")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.mu)
                Text(store.schedule[todayKey] ?? "未排")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(store.schedule[todayKey].map { Theme.shift($0) } ?? Theme.mu)
            }
            Spacer(minLength: 6)
            VStack(alignment: .leading, spacing: 2) {
                Text("明天")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.mu)
                Text(store.schedule[tomorrowKey] ?? "未排")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(store.schedule[tomorrowKey].map { Theme.shift($0) } ?? Theme.mu)
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 15))
                    .foregroundColor(Theme.mu)
                    .frame(width: 30, height: 30)
            }
        }
        .padding(14)
        .background(Theme.s1)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private var monthBar: some View {
        HStack {
            Button {
                shiftMonth(-1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Theme.tx)
                    .frame(width: 36, height: 36)
                    .background(Theme.s1)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
            }

            Spacer()

            Text("\(year)年\(mon)月")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(Theme.tx)

            Spacer()

            Button {
                shiftMonth(1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Theme.tx)
                    .frame(width: 36, height: 36)
                    .background(Theme.s1)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
            }
        }
    }

    private var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
            ForEach(0..<7, id: \.self) { i in
                Text(["一", "二", "三", "四", "五", "六", "日"][i])
                    .font(.system(size: 12))
                    .foregroundColor(Theme.mu)
                    .padding(.bottom, 2)
            }
            ForEach(0..<offset, id: \.self) { _ in
                Color.clear.frame(height: 46)
            }
            ForEach(1...daysInMonth, id: \.self) { d in
                cell(d)
            }
        }
    }

    private func cell(_ d: Int) -> some View {
        let k = String(format: "%04d-%02d-%02d", year, mon, d)
        let v = store.schedule[k]
        return Button {
            editing = DayKey(id: k)
        } label: {
            VStack(spacing: 3) {
                Text("\(d)")
                    .font(.system(size: 13))
                    .foregroundColor(v == nil ? Theme.mu : Theme.tx)
                if let v = v {
                    Text(v)
                        .font(.system(size: 10))
                        .foregroundColor(Theme.shift(v))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(v == nil ? Theme.s1 : Theme.s2)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(k == todayKey ? Theme.ac : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func shiftMonth(_ delta: Int) {
        if let m = cal.date(byAdding: .month, value: delta, to: month) {
            month = m
        }
    }
}

struct DayEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let key: String

    @State private var custom = ""

    private let presets = ["早班", "中班", "晚班", "夜班", "休", "年假"]
    private let wd = ["日", "一", "二", "三", "四", "五", "六"]

    private var title: String {
        let p = key.split(separator: "-").map { Int($0) ?? 0 }
        guard p.count == 3 else { return key }
        let c = Calendar(identifier: .gregorian)
        var comps = DateComponents()
        comps.year = p[0]
        comps.month = p[1]
        comps.day = p[2]
        let d = c.date(from: comps) ?? Date()
        let w = c.component(.weekday, from: d)
        return "\(p[1])月\(p[2])日 周\(wd[w - 1])"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Theme.tx)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                ForEach(presets, id: \.self) { p in
                    let on = store.schedule[key] == p
                    Button {
                        store.setDay(key, p)
                        dismiss()
                    } label: {
                        Text(p)
                            .font(.system(size: 14))
                            .foregroundColor(on ? Theme.ac : Theme.tx)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(on ? Theme.ac.opacity(0.12) : Theme.s2)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(on ? Theme.ac : Theme.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                TextField("自定义…", text: $custom)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(Theme.s1)
                    .foregroundColor(Theme.tx)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))

                Button {
                    let v = custom.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !v.isEmpty {
                        store.setDay(key, v)
                        dismiss()
                    }
                } label: {
                    Text("确定")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.ink)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Theme.ac)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            HStack(spacing: 8) {
                Button {
                    store.setDay(key, nil)
                    dismiss()
                } label: {
                    Text("清除")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.tx)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.s2)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                Button {
                    dismiss()
                } label: {
                    Text("关闭")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.tx)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.s2)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(18)
        .background(Theme.s1.ignoresSafeArea())
        .presentationDetents([.height(310)])
        .presentationDragIndicator(.visible)
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var url = API.shared.base

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("服务器地址")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(Theme.tx)

            TextField("https://xxx.ts.net", text: $url)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .padding(12)
                .background(Theme.s1)
                .foregroundColor(Theme.tx)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))

            Text("手机需要连上 Tailscale 才能访问")
                .font(.system(size: 12))
                .foregroundColor(Theme.mu)

            HStack(spacing: 8) {
                Button {
                    API.shared.base = url
                    dismiss()
                } label: {
                    Text("保存")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Theme.ac)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Button {
                    dismiss()
                } label: {
                    Text("取消")
                        .font(.system(size: 15))
                        .foregroundColor(Theme.tx)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Theme.s2)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(18)
        .background(Theme.s1.ignoresSafeArea())
        .presentationDetents([.height(260)])
        .presentationDragIndicator(.visible)
    }
}
