//
//  SignatureStatusView.swift
//  iKiwi
//
//  "App 到期日": iKiwi's own signature, read locally (no device connection), with the
//  device-wide list kept behind a guarded entry.
//

import SwiftUI

struct SignatureStatusView: View {
    @State private var expiry = SignatureExpiry.expirationDate
    @State private var confirmed = SignatureExpiry.isConfirmedOnDevice
    @State private var isQuerying = false
    @State private var queryMessage: String?

    private func color(for expiry: Date) -> Color {
        let days = expiry.timeIntervalSinceNow / 86_400
        if days < 1 { return .red }
        if days < SignatureExpiryChecker.warningDays { return .orange }
        return .green
    }

    @MainActor
    private func queryActual() async {
        guard !isQuerying else { return }
        isQuerying = true
        // Pressing the button is a deliberate retry, even after a crash last time.
        ProfileLoadGuard.finish()
        switch await SignatureExpiry.queryInstalledExpiration() {
        case .found(let date):
            expiry = SignatureExpiry.expirationDate
            confirmed = SignatureExpiry.isConfirmedOnDevice
            queryMessage = "手機上的實際到期日：\(SignatureExpiry.dateText(date))。"
        case .notFound:
            queryMessage = "手機上找不到這個 app 的描述檔。"
        case .unavailable(let text):
            queryMessage = text
        }
        isQuerying = false
    }

    var body: some View {
        List {
            Section {
                if let expiry {
                    LabeledContent("到期時間", value: SignatureExpiry.dateText(expiry))
                    LabeledContent("剩餘時間") {
                        Text(SignatureExpiry.remainingText(until: expiry))
                            .foregroundStyle(color(for: expiry))
                    }
                } else {
                    Text("讀不到簽章資訊（可能不是用 SideStore 安裝）。")
                        .foregroundStyle(.secondary)
                }
                Button {
                    Task { await queryActual() }
                } label: {
                    Label(isQuerying ? "查詢中…" : "查詢實際到期日", systemImage: "checkmark.shield")
                }
                .disabled(isQuerying)
                if let queryMessage {
                    Text(queryMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button {
                    SignatureExpiry.openSideStore()
                } label: {
                    Label("前往 SideStore 更新簽章", systemImage: "arrow.triangle.2.circlepath")
                }
            } header: {
                Text("iKiwi")
            } footer: {
                Text((confirmed ? "這個日期已向手機確認。" : "這個日期來自 app 裡的描述檔。")
                     + "用 SideStore「重新整理」後，手機上的描述檔會更新，但 app 裡的那份不會，所以日期可能偏早；按「查詢實際到期日」會向手機確認（需要 LocalDevVPN 連線）。每天第一次打開 iKiwi 時，剩不到 3 天會提醒你。")
            }

            Section {
                NavigationLink {
                    ProfileGateView()
                } label: {
                    Label("查看其他 App 的到期日（進階）", systemImage: "list.bullet")
                }
            } footer: {
                Text("這會連到手機讀取所有描述檔，需要 LocalDevVPN 連線。")
            }
        }
        .navigationTitle("App 到期日")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Opens the device-wide list unless the last attempt ended in a crash.
struct ProfileGateView: View {
    @State private var allowed = !ProfileLoadGuard.crashedLastTime

    var body: some View {
        if allowed {
            ProfileView()
        } else {
            VStack(spacing: 16) {
                ContentUnavailableView(
                    "上次載入時 app 閃退了",
                    systemImage: "exclamationmark.triangle",
                    description: Text("為避免再次閃退，這一頁沒有自動載入。上次停在：\(ProfileLoadGuard.lastStage)")
                )
                Button("仍要嘗試") {
                    ProfileLoadGuard.finish()
                    allowed = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
