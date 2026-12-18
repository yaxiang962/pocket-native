import Foundation

struct APIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

struct PingInfo: Decodable {
    let ok: Bool?
    let ai: Bool?
}

struct Clip: Codable, Identifiable, Hashable {
    let id: String
    let text: String
    let from: String
    let at: Double
}

struct RemoteFile: Codable, Identifiable, Hashable {
    let name: String
    let size: Int
    let at: Double
    var id: String { name }
}

struct StateResp: Decodable {
    let value: [String: String]?
    let at: Double?
}

struct RunStart: Decodable {
    let id: String
}

struct RunState: Decodable {
    let out: String
    let len: Int
    let done: Bool
    let code: Int?
}

struct AIResp: Decodable {
    let text: String
}

struct WriteTemplate {
    let name: String
    let sys: String
}

let WRITE_TEMPLATES: [WriteTemplate] = [
    WriteTemplate(name: "汇报", sys: "你是职场写作助手。把用户零散的口述整理成发给领导的工作汇报消息。要求：先结论后细节，必要时分点，不超过 4 点；不夸大、不编造数据；语气平实克制，不用感叹号。只输出消息正文，不要任何解释。"),
    WriteTemplate(name: "请示", sys: "你是职场写作助手。把用户的口述整理成向领导请示的消息。要求：第一句说清要请示什么；给出 2 到 3 个方案和你的建议；结尾请领导定夺。语气得体，不卑微。只输出消息正文，不要任何解释。"),
    WriteTemplate(name: "请假", sys: "你是职场写作助手。把用户的口述整理成请假消息。要求：说明时间、事由、期间工作安排或交接人；语气得体，不啰嗦。只输出消息正文，不要任何解释。"),
    WriteTemplate(name: "回复", sys: "你是职场写作助手。把用户的草稿改写成回复领导的消息。要求：态度配合，给出明确时间点或下一步动作，不推诿；简洁。只输出消息正文，不要任何解释。"),
    WriteTemplate(name: "自定义", sys: "")
]

final class API {
    static let shared = API()

    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 20
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: cfg)
    }

    var base: String {
        get {
            UserDefaults.standard.string(forKey: "pocket.base")
                ?? "https://desktop-4mjb8at.tail15a27.ts.net"
        }
        set {
            var v = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            while v.hasSuffix("/") { v.removeLast() }
            UserDefaults.standard.set(v, forKey: "pocket.base")
        }
    }

    private func encodePath(_ s: String) -> String {
        var cs = CharacterSet.urlQueryAllowed
        cs.remove(charactersIn: "&+=?#")
        return s.addingPercentEncoding(withAllowedCharacters: cs) ?? s
    }

    func raw(_ path: String, method: String = "GET", body: Any? = nil) async throws -> Data {
        guard let url = URL(string: base + path) else {
            throw APIError(message: "服务器地址无效")
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 20
        if let body = body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await session.data(for: req)
        } catch {
            throw APIError(message: "连不上电脑（检查 Tailscale 和服务是否开着）")
        }
        guard let http = resp as? HTTPURLResponse else {
            throw APIError(message: "没有响应")
        }
        if http.statusCode >= 400 {
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let msg = obj["error"] as? String {
                throw APIError(message: msg)
            }
            throw APIError(message: "HTTP \(http.statusCode)")
        }
        return data
    }

    func decode<T: Decodable>(_ type: T.Type, _ path: String) async throws -> T {
        let d = try await raw(path)
        do {
            return try JSONDecoder().decode(T.self, from: d)
        } catch {
            throw APIError(message: "数据格式不对")
        }
    }

    func post<T: Decodable>(_ type: T.Type, _ path: String, _ body: Any) async throws -> T {
        let d = try await raw(path, method: "POST", body: body)
        do {
            return try JSONDecoder().decode(T.self, from: d)
        } catch {
            throw APIError(message: "数据格式不对")
        }
    }

    func postVoid(_ path: String, _ body: Any) async throws {
        _ = try await raw(path, method: "POST", body: body)
    }

    func upload(name: String, data: Data) async throws {
        guard let url = URL(string: base + "/api/files?name=" + encodePath(name)) else {
            throw APIError(message: "服务器地址无效")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 120
        req.httpBody = data
        let d: Data
        let resp: URLResponse
        do {
            (d, resp) = try await session.data(for: req)
        } catch {
            throw APIError(message: "上传失败：连不上电脑")
        }
        guard let http = resp as? HTTPURLResponse else {
            throw APIError(message: "没有响应")
        }
        if http.statusCode >= 400 {
            if let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
               let msg = obj["error"] as? String {
                throw APIError(message: msg)
            }
            throw APIError(message: "HTTP \(http.statusCode)")
        }
    }

    func downloadURL(name: String) -> URL? {
        URL(string: base + "/api/files/" + encodePath(name))
    }
}
