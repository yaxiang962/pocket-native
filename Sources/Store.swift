import Foundation
import SwiftUI

@MainActor
final class Store: ObservableObject {
    @Published var schedule: [String: String] = [:]
    @Published var clips: [Clip] = []
    @Published var files: [RemoteFile] = []
    @Published var online = false
    @Published var aiReady = false

    private var localAt: Double {
        get { UserDefaults.standard.double(forKey: "pocket.scheduleAt") }
        set { UserDefaults.standard.set(newValue, forKey: "pocket.scheduleAt") }
    }

    private var scheduleURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("schedule.json")
    }

    init() {
        loadLocal()
    }

    private func loadLocal() {
        if let d = try? Data(contentsOf: scheduleURL),
           let obj = try? JSONDecoder().decode([String: String].self, from: d) {
            schedule = obj
        }
    }

    private func persistLocal() {
        if let d = try? JSONEncoder().encode(schedule) {
            try? d.write(to: scheduleURL, options: .atomic)
        }
    }

    func setDay(_ key: String, _ value: String?) {
        if let v = value, !v.isEmpty {
            schedule[key] = v
        } else {
            schedule.removeValue(forKey: key)
        }
        persistLocal()
        localAt = Date().timeIntervalSince1970 * 1000
        let snap = schedule
        let at = localAt
        Task {
            try? await API.shared.postVoid("/api/state/schedule", ["value": snap, "at": at])
        }
    }

    func refresh() async {
        await ping()
        await syncSchedule()
        await loadClips()
        await loadFiles()
    }

    func ping() async {
        do {
            let p = try await API.shared.decode(PingInfo.self, "/api/ping")
            online = true
            aiReady = p.ai ?? false
        } catch {
            online = false
        }
    }

    func syncSchedule() async {
        do {
            let d = try await API.shared.raw("/api/state/schedule")
            if let s = try? JSONDecoder().decode(StateResp.self, from: d),
               let at = s.at, at > localAt {
                schedule = s.value ?? [:]
                localAt = at
                persistLocal()
            } else if localAt > 0 {
                let snap = schedule
                let at = localAt
                try? await API.shared.postVoid("/api/state/schedule", ["value": snap, "at": at])
            }
        } catch {
        }
    }

    func loadClips() async {
        if let c = try? await API.shared.decode([Clip].self, "/api/clip") {
            clips = c
        }
    }

    func loadFiles() async {
        if let f = try? await API.shared.decode([RemoteFile].self, "/api/files") {
            files = f
        }
    }

    func sendClip(_ text: String) async throws {
        try await API.shared.postVoid("/api/clip", ["text": text, "from": "phone"])
        await loadClips()
    }

    func deleteClip(_ id: String) async {
        _ = try? await API.shared.raw("/api/clip/\(id)", method: "DELETE")
        await loadClips()
    }

    func deleteFile(_ name: String) async {
        let enc = name.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? name
        _ = try? await API.shared.raw("/api/files/\(enc)", method: "DELETE")
        await loadFiles()
    }

    func uploadFile(name: String, data: Data) async throws {
        try await API.shared.upload(name: name, data: data)
        await loadFiles()
    }
}
