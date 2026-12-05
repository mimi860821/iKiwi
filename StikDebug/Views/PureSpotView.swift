//
//  PureSpotView.swift
//  iKiwi
//
//  The "純點" page of the favorites: a list of spots (latitude, longitude, category)
//  read from the community map at pikmin.talllkai.com. The list is read on this phone
//  when needed and kept for a few days; nothing is uploaded anywhere.
//

import SwiftUI
import CoreLocation
import WebKit

struct PureSpot: Codable {
    var lat: Double
    var lon: Double
    var type: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }
}

/// Names for the category values the map uses. Anything not listed shows its raw value.
enum PureSpotTypeNames {
    static let names: [String: String] = [:]

    static func label(for type: String) -> String {
        if let name = names[type] { return name }
        return Double(type) != nil ? "類別 \(type)" : type
    }
}

// MARK: - Reading the map page

enum PureSpotParser {
    /// The page keeps its data as `atob("…")`: base64 of a gzip-compressed JSON list.
    static func parsePage(_ html: String) -> [PureSpot]? {
        guard let regex = try? NSRegularExpression(
            pattern: #"atob\(\s*("(?:[^"\\]|\\.)*")\s*\)"#,
            options: [.dotMatchesLineSeparators]
        ),
        let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
        let range = Range(match.range(at: 1), in: html),
        let literal = try? JSONSerialization.jsonObject(
            with: Data(html[range].utf8),
            options: [.fragmentsAllowed]
        ) as? String,
        let compressed = Data(base64Encoded: literal, options: [.ignoreUnknownCharacters]),
        let json = gunzip(compressed) else {
            return nil
        }
        return parseJSON(json)
    }

    /// A JSON list of spots. Accepts `Lat/Lon/Type` as well as `lat/lon/type` (or lng).
    static func parseJSON(_ data: Data) -> [PureSpot]? {
        guard let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return nil
        }

        func number(_ value: Any?) -> Double? {
            if let number = value as? NSNumber { return number.doubleValue }
            if let text = value as? String { return Double(text) }
            return nil
        }
        func first(_ item: [String: Any], _ keys: [String]) -> Any? {
            for key in keys {
                if let value = item[key] { return value }
            }
            return nil
        }

        var result: [PureSpot] = []
        result.reserveCapacity(list.count)
        for item in list {
            guard let lat = number(first(item, ["Lat", "lat", "Latitude", "latitude"])),
                  let lon = number(first(item, ["Lon", "lon", "Lng", "lng", "Longitude", "longitude"])),
                  abs(lat) <= 90, abs(lon) <= 180 else {
                continue
            }
            var type = "?"
            if let raw = first(item, ["Type", "type"]) {
                if let number = raw as? NSNumber {
                    type = number.stringValue
                } else if let text = raw as? String, !text.isEmpty {
                    type = text
                }
            }
            result.append(PureSpot(lat: lat, lon: lon, type: type))
        }
        return result.isEmpty ? nil : result
    }

    /// Unpacks gzip data: skips the gzip header and trailer, the rest is plain deflate.
    static func gunzip(_ data: Data) -> Data? {
        let bytes = [UInt8](data)
        guard bytes.count > 18, bytes[0] == 0x1f, bytes[1] == 0x8b, bytes[2] == 8 else {
            return nil
        }
        let flags = bytes[3]
        var index = 10
        if flags & 0x04 != 0 {
            guard index + 2 <= bytes.count else { return nil }
            index += 2 + Int(bytes[index]) + Int(bytes[index + 1]) << 8
        }
        if flags & 0x08 != 0 {
            while index < bytes.count, bytes[index] != 0 { index += 1 }
            index += 1
        }
        if flags & 0x10 != 0 {
            while index < bytes.count, bytes[index] != 0 { index += 1 }
            index += 1
        }
        if flags & 0x02 != 0 { index += 2 }
        guard index < bytes.count - 8 else { return nil }

        let body = Data(bytes[index..<(bytes.count - 8)])
        guard let inflated = try? (body as NSData).decompressed(using: .zlib) else { return nil }
        return inflated as Data
    }
}

// MARK: - Reading the page in a hidden browser

/// Opens the map page in a small invisible browser and runs the page's own steps
/// there (read the data, decode it, unzip it), so the site sees an ordinary browser.
@MainActor
final class PureSpotWebFetcher: NSObject, WKNavigationDelegate {
    private var webView: WKWebView?
    private var continuation: CheckedContinuation<String, Error>?
    private var attempts = 0
    private var finished = false

    private static let script = """
    const html = await (await fetch('/PureSpot/Map')).text();
    const match = html.match(/atob\\((".*?")\\)/s);
    if (!match) {
      return JSON.stringify({ error: 'no-atob', title: document.title, length: html.length, head: html.slice(0, 120) });
    }
    const b64 = JSON.parse(match[1]);
    const bytes = Uint8Array.from(atob(b64), c => c.charCodeAt(0));
    return await new Response(
      new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))
    ).text();
    """

    func fetchJSON() async throws -> String {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
            self.continuation = continuation

            let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 1, height: 1), configuration: WKWebViewConfiguration())
            web.navigationDelegate = self
            web.alpha = 0.01
            web.isUserInteractionEnabled = false
            // A web view that is on screen (however small) keeps running reliably.
            let window = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }
            window?.addSubview(web)
            webView = web
            web.load(URLRequest(url: PureSpotStore.sourceURL))

            // Give up after a minute.
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(60))
                self?.finish(.failure(SharedListError.message("網頁等了一分鐘還沒有回應。")))
            }
        }
    }

    private func finish(_ result: Result<String, Error>) {
        guard !finished else { return }
        finished = true
        webView?.removeFromSuperview()
        webView = nil
        continuation?.resume(with: result)
        continuation = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        attempts += 1
        Task { @MainActor in
            do {
                let value = try await webView.callAsyncJavaScript(
                    Self.script,
                    arguments: [:],
                    in: nil,
                    contentWorld: .page
                )
                let text = (value as? String) ?? ""
                // A "checking your browser" page comes first on some sites: try again
                // once the real page has loaded.
                if text.contains("\"error\":\"no-atob\""), attempts < 3 {
                    return
                }
                finish(.success(text))
            } catch {
                if attempts < 3 { return }
                finish(.failure(error))
            }
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finish(.failure(error))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finish(.failure(error))
    }
}

// MARK: - Store

@MainActor
final class PureSpotStore: ObservableObject {
    static let shared = PureSpotStore()

    static let sourceURL = URL(string: "https://pikmin.talllkai.com/PureSpot/Map")!
    private static let staleAfter: TimeInterval = 7 * 86_400

    enum State: Equatable {
        case idle
        case loading
        case failed(String)
    }

    @Published private(set) var spots: [PureSpot] = []
    @Published private(set) var fetchedAt: Date?
    @Published private(set) var state: State = .idle

    private struct Saved: Codable {
        var fetchedAt: Date
        var spots: [PureSpot]
    }

    private let fileURL: URL

    private init() {
        let directory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Wayfarer", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("purespots.json")

        if let raw = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode(Saved.self, from: raw) {
            spots = saved.spots
            fetchedAt = saved.fetchedAt
        }
    }

    /// (type, count), the biggest group first.
    var categories: [(type: String, count: Int)] {
        Dictionary(grouping: spots, by: { $0.type })
            .map { (type: $0.key, count: $0.value.count) }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.type < $1.type }
    }

    /// Reads the map when there is nothing yet, or the list is older than a week.
    func refreshIfStale() async {
        if spots.isEmpty || fetchedAt.map({ Date().timeIntervalSince($0) > Self.staleAfter }) ?? true {
            await refresh()
        }
    }

    func refresh() async {
        guard state != .loading else { return }
        state = .loading

        // 1. In a hidden browser (works when the site expects a real browser).
        var detail = ""
        do {
            let json = try await PureSpotWebFetcher().fetchJSON()
            if let parsed = PureSpotParser.parseJSON(Data(json.utf8)) {
                store(parsed)
                return
            }
            detail = "網頁回傳的內容讀不出來：" + String(json.prefix(200))
        } catch {
            detail = "瀏覽器讀取失敗：" + error.localizedDescription
        }

        // 2. A plain download of the page.
        do {
            var request = URLRequest(url: Self.sourceURL, timeoutInterval: 30)
            request.setValue(
                "iKiwi/1.0 (personal iOS app; https://github.com/mimi860821/iKiwi)",
                forHTTPHeaderField: "User-Agent"
            )
            request.setValue("text/html", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                state = .failed("網站回應 \(http.statusCode)。\n\(detail)")
                return
            }
            if let html = String(data: data, encoding: .utf8),
               let parsed = PureSpotParser.parsePage(html) {
                store(parsed)
                return
            }
            state = .failed("讀不到資料，網站可能改版或不讓 app 讀取。\n\(detail)")
        } catch {
            state = .failed("\(Self.describe(error))\n\(detail)")
        }
    }

    /// Takes the clipboard: either the whole page source or the JSON list.
    func importClipboard() -> String {
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            return "剪貼簿是空的。"
        }
        let parsed = text.contains("atob(")
            ? PureSpotParser.parsePage(text)
            : PureSpotParser.parseJSON(Data(text.utf8))
        guard let parsed else {
            return "剪貼簿的內容讀不出來，請確認是座標的 JSON 清單。"
        }
        store(parsed)
        return "已匯入 \(parsed.count) 個點。"
    }

    private func store(_ parsed: [PureSpot]) {
        spots = parsed
        fetchedAt = Date()
        state = .idle
        if let encoded = try? JSONEncoder().encode(Saved(fetchedAt: Date(), spots: parsed)) {
            try? encoded.write(to: fileURL, options: .atomic)
        }
    }

    private static func describe(_ error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return "目前沒有網路。已經讀過的資料仍可使用。"
            case .timedOut:
                return "連線逾時，請稍後再試。"
            default:
                return "連不上網站（\(urlError.code.rawValue)）。"
            }
        }
        return "讀取失敗：\(error.localizedDescription)"
    }
}

// MARK: - View

private struct PureSpotRow: Identifiable {
    let id: Int
    let spot: PureSpot
    let distance: Double?
}

struct PureSpotView: View {
    /// Where the phone is now: the nearest spots come first.
    let referenceCoordinate: CLLocationCoordinate2D?
    let onTeleport: (CoordinateFavorite) -> Void

    @ObservedObject private var store = PureSpotStore.shared
    @AppStorage("wayfarer.pureSpotType") private var selectedType = "all"
    @State private var shownCount = 200
    @State private var message: String?
    @State private var categorySearch = ""

    private static let step = 200

    private var rows: [PureSpotRow] {
        let matching = store.spots.enumerated().compactMap { index, spot -> PureSpotRow? in
            if selectedType != "all" && spot.type != selectedType { return nil }
            let distance = referenceCoordinate.map {
                WayfarerRouteBuilder.straightDistance($0, spot.coordinate)
            }
            return PureSpotRow(id: index, spot: spot, distance: distance)
        }
        guard referenceCoordinate != nil else { return matching }
        return matching.sorted { ($0.distance ?? 0) < ($1.distance ?? 0) }
    }

    var body: some View {
        let allRows = rows
        VStack(spacing: 0) {
            header
            categorySearchField
            categoryChips

            if store.spots.isEmpty {
                emptyState
            } else {
                List {
                    Section {
                        ForEach(allRows.prefix(shownCount)) { row in
                            Button {
                                teleport(row.spot)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(String(format: "%.5f, %.5f", row.spot.lat, row.spot.lon))
                                        .font(.body.monospacedDigit())
                                        .foregroundStyle(.primary)
                                    Text(subtitle(for: row))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        if allRows.count > shownCount {
                            Button("再顯示 \(Self.step) 筆（還有 \(allRows.count - shownCount) 筆）") {
                                shownCount += Self.step
                            }
                        }
                    } header: {
                        Text("符合的點：\(allRows.count) 個" + (referenceCoordinate == nil ? "" : "，由近到遠"))
                    }
                }
                .listStyle(.plain)
            }

            HintFooter(text: "點一下瞬移到那個位置。資料來自 pikmin.talllkai.com，只存在這支手機裡，不會上傳。")
        }
        .task {
            await store.refreshIfStale()
        }
        .onChange(of: selectedType) { _, _ in
            shownCount = Self.step
        }
        .alert("純點", isPresented: Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )) {
            Button("好", role: .cancel) { }
        } message: {
            Text(message ?? "")
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.spots.isEmpty ? "還沒有資料" : "共 \(store.spots.count) 個點")
                    .font(.subheadline.weight(.semibold))
                if let fetched = store.fetchedAt {
                    Text("更新於 \(Self.dateText(fetched))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if store.state == .loading {
                ProgressView().controlSize(.small)
            }
            Button {
                Task { await store.refresh() }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .disabled(store.state == .loading)
            .accessibilityLabel("更新資料")

            Button {
                message = store.importClipboard()
            } label: {
                Image(systemName: "doc.on.clipboard")
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("從剪貼簿匯入")
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private var categorySearchField: some View {
        TextField("搜尋類別", text: $categorySearch)
            .textFieldStyle(.roundedBorder)
            .autocorrectionDisabled()
            .padding(.horizontal)
            .padding(.bottom, 6)
    }

    /// The categories that match the search (the one in use always stays).
    private var matchingCategories: [(type: String, count: Int)] {
        let needle = categorySearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return store.categories }
        return store.categories.filter { category in
            category.type == selectedType
                || category.type.lowercased().contains(needle)
                || PureSpotTypeNames.label(for: category.type).lowercased().contains(needle)
        }
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("全部 \(store.spots.count)", value: "all")
                ForEach(matchingCategories, id: \.type) { category in
                    chip("\(PureSpotTypeNames.label(for: category.type)) \(category.count)", value: category.type)
                }
                if !categorySearch.isEmpty && matchingCategories.isEmpty {
                    Text("找不到符合的類別")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)
        }
        .padding(.bottom, 6)
    }

    private func chip(_ title: String, value: String) -> some View {
        Button {
            selectedType = value
        } label: {
            Text(title)
                .font(.footnote)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selectedType == value ? Color.accentColor : Color.secondary.opacity(0.15), in: Capsule())
                .foregroundStyle(selectedType == value ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            switch store.state {
            case .loading:
                ProgressView("讀取中…")
            case .failed(let text):
                Image(systemName: "exclamationmark.triangle")
                    .font(.largeTitle)
                    .foregroundStyle(.orange)
                Text(text)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Text("備案：用電腦把網頁原始碼或整理好的 JSON 清單複製起來，傳到手機後，按右上角的剪貼簿圖示匯入。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            case .idle:
                Text("按右上角的重新整理圖示讀取資料。")
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func subtitle(for row: PureSpotRow) -> String {
        var text = PureSpotTypeNames.label(for: row.spot.type)
        if let distance = row.distance {
            text += distance < 1000
                ? String(format: " · 距你 %.0f 公尺", distance)
                : String(format: " · 距你 %.1f 公里", distance / 1000)
        }
        return text
    }

    private func teleport(_ spot: PureSpot) {
        onTeleport(CoordinateFavorite(
            name: "純點 · \(PureSpotTypeNames.label(for: spot.type))",
            latitude: spot.lat,
            longitude: spot.lon,
            categoryID: nil
        ))
    }

    private static func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "M/d HH:mm"
        return formatter.string(from: date)
    }
}
