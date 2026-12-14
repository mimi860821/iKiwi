import SwiftUI

struct OnDevicePairingView: View {
    @ObservedObject var service: OnDevicePairingService
    @State private var appleTVPIN = ""
    @State private var pairingAppleTV = false
    @State private var showingAppPlacement = false

    var body: some View {
        Form {
            content
        }
        .navigationTitle("建立配對檔")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.default, value: service.phase)
        .sheet(isPresented: $showingAppPlacement) {
            if let url = service.exportURL {
                PairingFilePlacementView(pairingFileURL: url, target: service.placementTarget)
            }
        }
        .onDisappear {
            service.cancel()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch service.phase {
        case .idle:
            if !Self.supportsOnDevicePairing {
                Section {
                    Label("這支手機的系統版本低於 iOS 27，「設定」裡不會出現配對選項。請改用電腦產生配對檔，再用「匯入配對檔」匯入 iKiwi。", systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
            }
            Section {
                Button {
                    pairingAppleTV = false
                    service.start(discoverAppleTVs: false)
                } label: {
                    Label("配對 iPhone 或 iPad", systemImage: "iphone")
                }
                Button {
                    pairingAppleTV = true
                    service.start(advertisePhone: false)
                } label: {
                    Label("配對 Apple TV", systemImage: "appletv")
                }
            } footer: {
                Text("不用電腦就能建立配對檔，完成後 iKiwi 會直接使用，不需要再複製檔案。要配對的 iPhone 或 iPad 必須是 iOS／iPadOS 27 以上，也可以配對 Apple TV。")
            }

        case .discovering:
            if pairingAppleTV {
                Section {
                    if service.appleTVDevices.isEmpty {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("正在尋找 Apple TV…")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        ForEach(service.appleTVDevices) { device in
                            Button {
                                appleTVPIN = ""
                                service.pairAppleTV(device)
                            } label: {
                                Label(device.name, systemImage: "appletv")
                            }
                        }
                    }
                } header: {
                    Text("選擇 Apple TV")
                } footer: {
                    Text("在 Apple TV 上打開「設定 › 遙控器與裝置 › 遙控 App 與裝置」。")
                }
            } else {
                Section {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("正在等待裝置連線…")
                            .foregroundStyle(.secondary)
                    }
                }
                Section {
                    guideStep(1, "在要配對的裝置上打開「設定」。")
                    guideStep(2, "前往「隱私權與安全性 › 開發者模式」，捲到最下面。")
                    guideStep(3, "點「與 \(service.hostname) 配對」（Pair with \(service.hostname)）。")
                    guideStep(4, "輸入 iKiwi 畫面或通知裡顯示的配對碼。")
                } header: {
                    Text("在 iPhone 或 iPad 上")
                } footer: {
                    Text("配對這支手機時，切到「設定」的期間 iKiwi 會在背景保持運作，配對碼也會以通知顯示。配對另一台裝置時，請讓這個畫面保持開啟以查看配對碼。")
                }
            }
            cancelSection

        case .waiting:
            Section {
                HStack(spacing: 12) {
                    ProgressView()
                    Text(service.mode == .appleTV
                         ? "正在與 \(service.selectedAppleTVName ?? "Apple TV") 配對…"
                         : "正在確認 iPhone 或 iPad 的配對…")
                }
            }
            cancelSection

        case .pin(let pin):
            Section {
                VStack(spacing: 14) {
                    Text(service.mode == .localDevice
                         ? "在這支手機的「設定」中輸入這組配對碼"
                         : "在另一台裝置上輸入這組配對碼")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                    Text(pin)
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .tracking(6)
                        .textSelection(.enabled)
                    ProgressView()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            cancelSection

        case .appleTVPIN:
            Section {
                TextField("六位數配對碼", text: $appleTVPIN)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 32, weight: .semibold, design: .rounded))
                    .onChange(of: appleTVPIN) { _, newValue in
                        appleTVPIN = String(newValue.filter { $0 >= "0" && $0 <= "9" }.prefix(6))
                    }
                Button("配對") {
                    service.submitAppleTVPIN(appleTVPIN)
                    appleTVPIN = ""
                }
                .disabled(appleTVPIN.count != 6)
            } header: {
                Text("與 \(service.selectedAppleTVName ?? "Apple TV") 配對")
            } footer: {
                Text("輸入 Apple TV 上顯示的六位數配對碼。")
            }
            cancelSection

        case .success(let name, let model, let isLocal):
            Section {
                Label("配對完成", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
                if !name.isEmpty || !model.isEmpty {
                    Text([name, model].filter { !$0.isEmpty }.joined(separator: " · "))
                        .foregroundStyle(.secondary)
                }
                if isLocal {
                    Label("iKiwi 已開始使用這份配對檔", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }
            Section {
                if service.exportURL != nil {
                    Button {
                        showingAppPlacement = true
                    } label: {
                        Label("放到其他 App（例如 SideStore）", systemImage: "square.and.arrow.down.on.square")
                    }
                }
                if let exportURL = service.exportURL {
                    ShareLink(item: exportURL) {
                        Label("匯出配對檔", systemImage: "square.and.arrow.up")
                    }
                }
            } footer: {
                Text(isLocal
                     ? "配對檔已存進 iKiwi。重新配對後，其他 App 手上的舊配對檔可能會失效，可以用上面的按鈕把這份放到 SideStore 等 App，或匯出備份。"
                     : "可以把這份配對檔放到被配對裝置上的支援 App，或匯出備份。")
            }

        case .failed(let message):
            Section {
                Label("配對失敗", systemImage: "xmark.octagon.fill")
                    .foregroundStyle(.red)
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            Section {
                Button("再試一次") {
                    service.reset()
                }
            }
        }
    }

    /// Pairing this phone with itself needs the "Pair with …" entry that iOS 27 added
    /// under Developer Mode.
    static var supportsOnDevicePairing: Bool {
        if #available(iOS 27.0, *) { return true }
        return false
    }

    private var cancelSection: some View {
        Section {
            Button("取消", role: .cancel) {
                service.cancel()
            }
        }
    }

    private func guideStep(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(.tint, in: Circle())
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct PairingFilePlacementView: View {
    @Environment(\.dismiss) private var dismiss
    let pairingFileURL: URL
    let target: PairingPlacementTarget?
    @State private var apps: [PairingDestinationApp] = []
    @State private var isLoading = true
    @State private var placingApp: PairingDestinationApp?
    @State private var pendingApp: PairingDestinationApp?
    @State private var message: String?
    @State private var isError = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if isLoading {
                        ProgressView("正在讀取已安裝的 App…")
                            .frame(maxWidth: .infinity)
                    } else if apps.isEmpty {
                        Text(target == nil
                             ? "這支手機上沒有找到支援的 App。"
                             : "被配對的裝置上沒有找到支援的 App。")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(apps) { app in
                            Button {
                                pendingApp = app
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(app.name)
                                    Text(app.bundleID)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .disabled(placingApp != nil)
                        }
                    }
                } header: {
                    Text("選擇 App")
                } footer: {
                    Text(target == nil
                         ? "需要開啟 LocalDevVPN。只會列出已知配對檔位置的 App，而且該 App 必須允許存取它的 Documents 資料夾。"
                         : "請讓兩台裝置連在同一個 Wi-Fi。App 清單讀取自被配對的裝置，而且該 App 必須允許存取它的 Documents 資料夾。")
                }
                if let placingApp {
                    Section {
                        ProgressView("正在把配對檔放進 \(placingApp.name)…")
                            .frame(maxWidth: .infinity)
                    }
                }
                if let message {
                    Section {
                        Label(message, systemImage: isError ? "exclamationmark.triangle" : "checkmark.circle")
                            .foregroundStyle(isError ? .red : .green)
                    }
                }
            }
            .navigationTitle("放置配對檔")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") { dismiss() }
                        .disabled(placingApp != nil)
                }
            }
            .confirmationDialog(
                "要取代 \(pendingApp?.name ?? "這個 App") 裡的配對檔嗎？",
                isPresented: Binding(
                    get: { pendingApp != nil },
                    set: { if !$0 { pendingApp = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingApp
            ) { app in
                Button("放置配對檔", role: .destructive) {
                    pendingApp = nil
                    place(in: app)
                }
                Button("取消", role: .cancel) { pendingApp = nil }
            } message: { app in
                Text("會寫入 Documents/\(app.path)，並取代原有的配對檔。")
            }
        }
        .interactiveDismissDisabled(placingApp != nil)
        .task {
            do {
                let loaded = try await Task.detached {
                    try JITEnableContext.shared.pairingDestinationApps(target: target)
                }.value
                guard !Task.isCancelled else { return }
                apps = loaded
            } catch {
                guard !Task.isCancelled else { return }
                isError = true
                message = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func place(in app: PairingDestinationApp) {
        placingApp = app
        message = nil
        Task {
            do {
                let data = try Data(contentsOf: pairingFileURL)
                try await Task.detached {
                    try JITEnableContext.shared.placePairingFile(data, in: app, target: target)
                }.value
                isError = false
                message = "已把配對檔放進 \(app.name)。"
            } catch {
                isError = true
                message = error.localizedDescription
            }
            placingApp = nil
        }
    }
}
