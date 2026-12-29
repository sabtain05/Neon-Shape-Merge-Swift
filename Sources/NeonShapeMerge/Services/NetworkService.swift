import Foundation

@MainActor
final class NetworkService: ObservableObject {
    @Published var playerId: String = ""
    @Published var username: String = ""
    @Published var totalPlayers: Int = 0
    @Published var classicBoard: [LeaderboardEntry] = []
    @Published var dailyBoard: [LeaderboardEntry] = []
    @Published var ticker: [String] = []

    private let storage: StorageService
    private let session: URLSession
    private var bestSubmittedClassic: Int = 0
    private var bestSubmittedDaily: Int = 0
    private var lastSubmit = Date.distantPast
    private var lastTicker = Date.distantPast
    private var lastTickerMsg: String = ""
    private var pollTask: Task<Void, Never>?

    init(storage: StorageService) {
        self.storage = storage
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 8
        config.timeoutIntervalForResource = 8
        self.session = URLSession(configuration: config)
    }

    func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.fetchNetworkData()
                try? await Task.sleep(nanoseconds: 15_000_000_000)
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    func sanitizeName(_ raw: String) -> String {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 _-")
        let filtered = String(raw.unicodeScalars.filter { allowed.contains($0) })
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !filtered.isEmpty {
            return String(filtered.prefix(15))
        }
        return "Guest_\(Int.random(in: 100...999))"
    }

    func getOrCreatePlayerId() -> String {
        if let saved = storage.string(forKey: "neon_player_id"),
           saved.count >= 6 && saved.count <= 32 {
            return saved
        }
        let ts = String(Int(Date().timeIntervalSince1970 * 1000), radix: 36)
        let salt = String(UInt32.random(in: 1000...UInt32.max), radix: 36)
        let generated = "p_\(ts)_\(salt)"
        storage.set(generated, forKey: "neon_player_id")
        return generated
    }

    func initProfile() async -> Bool {
        playerId = getOrCreatePlayerId()
        let savedName = (storage.string(forKey: "neon_username") ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !savedName.isEmpty {
            await registerProfile(savedName)
            return true
        }
        return false
    }

    func registerProfile(_ rawName: String) async {
        playerId = getOrCreatePlayerId()
        username = sanitizeName(rawName)
        storage.set(username, forKey: "neon_username")

        let nowMs = Int(Date().timeIntervalSince1970 * 1000)
        _ = await requestJson(
            method: "PUT",
            urlString: "\(GameConstants.firebaseDbUrl)/players/\(playerId).json",
            body: ["name": username, "time": nowMs]
        )
        await syncLeaderboardName(path: "/leaderboard_classic/\(playerId).json")
        await syncLeaderboardName(path: "/leaderboard_daily/\(utcDateSeed())/\(playerId).json")
        await fetchNetworkData()
    }

    private func syncLeaderboardName(path: String) async {
        let existing = await requestJson(method: "GET", urlString: "\(GameConstants.firebaseDbUrl)\(path)")
        if let dict = existing as? [String: Any], let sc = dict["score"] as? NSNumber {
            _ = await requestJson(
                method: "PUT",
                urlString: "\(GameConstants.firebaseDbUrl)\(path)",
                body: [
                    "name": username,
                    "score": sc.intValue,
                    "time": Int(Date().timeIntervalSince1970 * 1000)
                ]
            )
        }
    }

    func fetchNetworkData() async {
        let dayKey = String(utcDateSeed())
        async let shallowRes = requestJson(
            method: "GET",
            urlString: "\(GameConstants.firebaseDbUrl)/players.json?shallow=true"
        )
        async let classicRes = requestJson(
            method: "GET",
            urlString: "\(GameConstants.firebaseDbUrl)/leaderboard_classic.json?orderBy=%22score%22&limitToLast=10"
        )
        async let dailyRes = requestJson(
            method: "GET",
            urlString: "\(GameConstants.firebaseDbUrl)/leaderboard_daily/\(dayKey).json?orderBy=%22score%22&limitToLast=10"
        )
        async let tickerRes = requestJson(
            method: "GET",
            urlString: "\(GameConstants.firebaseDbUrl)/ticker.json?orderBy=%22time%22&limitToLast=5"
        )

        let (shallow, classic, daily, tick) = await (shallowRes, classicRes, dailyRes, tickerRes)
        if let map = shallow as? [String: Any] {
            totalPlayers = map.count
        }
        if let map = classic as? [String: Any], map["error"] == nil {
            classicBoard = Self.parseBoardData(map)
        }
        if let map = daily as? [String: Any], map["error"] == nil {
            dailyBoard = Self.parseBoardData(map)
        }
        if let map = tick as? [String: Any], map["error"] == nil {
            ticker = Self.parseTickerData(map)
        }
    }

    func submitScore(isDaily: Bool, score: Int) async {
        guard !playerId.isEmpty, !username.isEmpty, score > 0, score <= 500_000 else { return }
        let best = isDaily ? bestSubmittedDaily : bestSubmittedClassic
        guard score > best else { return }

        let now = Date()
        guard now.timeIntervalSince(lastSubmit) >= 3.0 else { return }
        lastSubmit = now

        let path = isDaily
            ? "/leaderboard_daily/\(utcDateSeed())/\(playerId).json"
            : "/leaderboard_classic/\(playerId).json"

        let res = await requestJson(
            method: "PUT",
            urlString: "\(GameConstants.firebaseDbUrl)\(path)",
            body: [
                "name": username,
                "score": score,
                "time": Int(now.timeIntervalSince1970 * 1000)
            ]
        )
        if res != nil {
            if isDaily { bestSubmittedDaily = max(bestSubmittedDaily, score) }
            else { bestSubmittedClassic = max(bestSubmittedClassic, score) }
            await fetchNetworkData()
        }
    }

    func pushMergeTicker(tier: Int) async {
        guard !username.isEmpty else { return }
        let now = Date()
        let msg = tier >= 10
            ? "\(username) hit SUPERNOVA!"
            : "\(username) forged Tier \(tier)!"
        let diff = now.timeIntervalSince(lastTicker)
        guard diff >= 5.0, !(msg == lastTickerMsg && diff < 30.0) else { return }
        lastTicker = now
        lastTickerMsg = msg

        _ = await requestJson(
            method: "POST",
            urlString: "\(GameConstants.firebaseDbUrl)/ticker.json",
            body: [
                "text": String(msg.prefix(44)),
                "time": Int(now.timeIntervalSince1970 * 1000)
            ]
        )
        await fetchNetworkData()
    }

    func computeNextRival(isDaily: Bool, currentScore: Int) -> RivalInfo {
        let board = isDaily ? dailyBoard : classicBoard
        for entry in board.reversed() {
            if entry.id != playerId && entry.score > currentScore {
                return RivalInfo(name: entry.name, pointsNeeded: entry.score - currentScore, isRankOne: false)
            }
        }
        if currentScore > 0 && !board.isEmpty {
            return RivalInfo(name: nil, pointsNeeded: 0, isRankOne: true)
        }
        return .none
    }

    nonisolated static func parseBoardData(_ data: [String: Any]) -> [LeaderboardEntry] {
        var entries: [LeaderboardEntry] = []
        for (key, value) in data {
            guard let dict = value as? [String: Any] else { continue }
            let rawName = (dict["name"] as? String) ?? "Anon"
            let name = String(rawName.prefix(15))
            let sc = (dict["score"] as? NSNumber)?.intValue ?? 0
            if sc > 0 && sc <= 500_000 {
                entries.append(LeaderboardEntry(id: key, name: name, score: sc))
            }
        }
        entries.sort { $0.score > $1.score }
        return Array(entries.prefix(10))
    }

    nonisolated static func parseTickerData(_ data: [String: Any]) -> [String] {
        var items: [(Int, String)] = []
        for value in data.values {
            guard let dict = value as? [String: Any] else { continue }
            let raw = (dict["text"] as? String) ?? ""
            let text = String(raw.prefix(44))
            let time = (dict["time"] as? NSNumber)?.intValue ?? 0
            if !text.isEmpty {
                items.append((time, text))
            }
        }
        items.sort { $0.0 > $1.0 }
        return Array(items.prefix(5).map(\.1))
    }

    private func requestJson(
        method: String,
        urlString: String,
        body: [String: Any]? = nil
    ) async -> Any? {
        guard let url = URL(string: urlString) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body {
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }
        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode),
                  !data.isEmpty else { return nil }
            return try? JSONSerialization.jsonObject(with: data)
        } catch {
            return nil
        }
    }
}
