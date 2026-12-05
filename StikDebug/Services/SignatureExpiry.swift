//
//  SignatureExpiry.swift
//  iKiwi
//
//  When this copy of iKiwi stops opening (the SideStore signature expires), read from
//  the provisioning profile inside the app, plus a once-a-day reminder.
//

import SwiftUI
import UIKit

enum InstalledExpiryResult {
    case found(Date)
    case notFound
    case unavailable(String)
}

enum SignatureExpiry {
    private static let installedKey = "wayfarer.installedExpiry"
    static let queryWorkedKey = "wayfarer.profileQueryWorked"

    /// The date to go by: the later of the profile inside the app and the last date
    /// the phone itself reported. SideStore's "Refresh" renews the profile on the phone
    /// but leaves the one inside the app as it was, so the embedded date alone is too
    /// early after a refresh.
    static var expirationDate: Date? {
        let embedded = embeddedExpiration
        let stored = UserDefaults.standard.double(forKey: installedKey)
        guard stored > 0 else { return embedded }
        let installed = Date(timeIntervalSince1970: stored)
        guard let embedded else { return installed }
        return max(embedded, installed)
    }

    /// True when the date shown came from the phone, not only from the app's own copy.
    static var isConfirmedOnDevice: Bool {
        let stored = UserDefaults.standard.double(forKey: installedKey)
        guard stored > 0 else { return false }
        guard let embedded = embeddedExpiration else { return true }
        return stored >= embedded.timeIntervalSince1970
    }

    /// Asks the phone for the profile that is installed for this app now (the same
    /// connection the "other apps" page uses). Needs LocalDevVPN.
    @MainActor
    static func queryInstalledExpiration() async -> InstalledExpiryResult {
        guard TunnelManager.shared.isConnected else {
            return .unavailable("LocalDevVPN 還沒連線，連線後再試。")
        }

        ProfileLoadGuard.mark("向手機讀取描述檔")
        let datas: [Data]
        do {
            datas = try await Task.detached(priority: .userInitiated) {
                try JITEnableContext.shared.fetchAllProfiles()
            }.value
        } catch {
            ProfileLoadGuard.finish()
            return .unavailable("讀取失敗：\(error.localizedDescription)")
        }

        ProfileLoadGuard.mark("解析描述檔")
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        var best: Date?
        for data in datas {
            let profile = Profile(data: data)
            guard profile.decodeError == nil,
                  let date = profile.expirationDate,
                  !bundleID.isEmpty,
                  profile.appId.hasSuffix(bundleID) else {
                continue
            }
            if best.map({ date > $0 }) ?? true {
                best = date
            }
        }
        ProfileLoadGuard.finish()

        guard let best else { return .notFound }
        UserDefaults.standard.set(best.timeIntervalSince1970, forKey: installedKey)
        UserDefaults.standard.set(true, forKey: queryWorkedKey)
        return .found(best)
    }

    /// The "ExpirationDate" of the profile SideStore embedded in this app.
    static var embeddedExpiration: Date? {
        guard let path = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
              let raw = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let start = raw.range(of: Data("<?xml".utf8)),
              let end = raw.range(of: Data("</plist>".utf8)) else {
            return nil
        }
        let plistData = raw.subdata(in: start.lowerBound..<end.upperBound)
        guard let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any] else {
            return nil
        }
        return plist["ExpirationDate"] as? Date
    }

    /// "2 天 5 小時", "7 小時", "不到 1 小時", "已經到期"
    static func remainingText(until expiry: Date, now: Date = Date()) -> String {
        let seconds = expiry.timeIntervalSince(now)
        if seconds <= 0 { return "已經到期" }
        let days = Int(seconds / 86_400)
        let hours = Int(seconds.truncatingRemainder(dividingBy: 86_400) / 3_600)
        if days > 0 { return "\(days) 天 \(hours) 小時" }
        if hours > 0 { return "\(hours) 小時" }
        return "不到 1 小時"
    }

    /// "11/25 14:30" (24-hour).
    static func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "M/d HH:mm"
        return formatter.string(from: date)
    }

    static func openSideStore() {
        guard let url = URL(string: "sidestore://") else { return }
        UIApplication.shared.open(url)
    }
}

struct SignatureExpiryInfo: Identifiable {
    let expiry: Date
    var id: Date { expiry }
}

@MainActor
final class SignatureExpiryChecker: ObservableObject {
    static let shared = SignatureExpiryChecker()

    static let warningDays = 3.0
    private static let lastCheckKey = "wayfarer.lastSignatureCheckDay"

    /// Set when the reminder should be shown.
    @Published var prompt: SignatureExpiryInfo?
    private var isChecking = false

    private static func dayString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// The first time iKiwi is opened on a given day: remind if fewer than 3 days
    /// are left. The day is marked as checked once the check has been made (or the
    /// user chose to update), so there is at most one reminder per day.
    ///
    /// A new version comes first: installing it refreshes the signature too, so the
    /// reminder only follows if that prompt was answered with "later" or "skip".
    func checkIfNeeded() {
        let today = Self.dayString(Date())
        guard UserDefaults.standard.string(forKey: Self.lastCheckKey) != today else { return }

        let updater = UpdateChecker.shared
        guard updater.launchCheckFinished, updater.available == nil else { return }

        guard SignatureExpiry.expirationDate != nil, !isChecking else { return }
        isChecking = true

        Task {
            // Once reading the phone's own date has worked here, use it: it is the
            // truth after a SideStore refresh. Wait a moment for the connection.
            if UserDefaults.standard.bool(forKey: SignatureExpiry.queryWorkedKey),
               !ProfileLoadGuard.crashedLastTime {
                var waited = 0
                while !TunnelManager.shared.isConnected, waited < 8 {
                    try? await Task.sleep(for: .seconds(1))
                    waited += 1
                }
                _ = await SignatureExpiry.queryInstalledExpiration()
            }
            isChecking = false
            finishCheck(day: today)
        }
    }

    private func finishCheck(day: String) {
        // The update prompt may have appeared in the meantime: it goes first.
        guard UpdateChecker.shared.available == nil,
              UserDefaults.standard.string(forKey: Self.lastCheckKey) != day,
              let expiry = SignatureExpiry.expirationDate else {
            return
        }
        UserDefaults.standard.set(day, forKey: Self.lastCheckKey)
        if expiry.timeIntervalSinceNow < Self.warningDays * 86_400 {
            prompt = SignatureExpiryInfo(expiry: expiry)
        }
    }

    /// Updating was chosen: the signature will be renewed, so no reminder today.
    func markCheckedToday() {
        UserDefaults.standard.set(Self.dayString(Date()), forKey: Self.lastCheckKey)
    }

    /// Used right after the update prompt closes; a short wait lets that alert finish
    /// going away before the next one appears.
    func checkAfterUpdatePrompt() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            self?.checkIfNeeded()
        }
    }
}

/// Runs the daily check when the app opens or returns to the foreground, and shows
/// the reminder.
struct SignatureExpiryPromptModifier: ViewModifier {
    @ObservedObject private var checker = SignatureExpiryChecker.shared
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .task {
                checker.checkIfNeeded()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    checker.checkIfNeeded()
                }
            }
            .alert(
                "簽章快到期了",
                isPresented: Binding(
                    get: { checker.prompt != nil },
                    set: { isPresented in
                        if !isPresented {
                            checker.prompt = nil
                        }
                    }
                ),
                presenting: checker.prompt
            ) { _ in
                Button("確認，前往 SideStore") {
                    checker.prompt = nil
                    SignatureExpiry.openSideStore()
                }
                Button("取消", role: .cancel) {
                    checker.prompt = nil
                }
            } message: { info in
                Text("iKiwi 的簽章還剩 \(SignatureExpiry.remainingText(until: info.expiry))（\(SignatureExpiry.dateText(info.expiry)) 到期）。到期後 app 會打不開，請到 SideStore 更新簽章。今天不會再提醒。"
                     + (SignatureExpiry.isConfirmedOnDevice
                        ? ""
                        : "\n\n這個日期是 app 裡的資料推算的。如果你剛用 SideStore「重新整理」過，實際日期會比較晚，可以到「工具 → App 到期日」按「查詢實際到期日」確認。"))
            }
    }
}

extension View {
    func signatureExpiryPrompt() -> some View {
        modifier(SignatureExpiryPromptModifier())
    }
}

/// Marks the risky device query on the "other apps" page, so a crash there is noticed
/// the next time and the page does not crash again by itself.
enum ProfileLoadGuard {
    private static let flagKey = "wayfarer.profileLoadInProgress"
    private static let stageKey = "wayfarer.profileLoadStage"

    static var crashedLastTime: Bool {
        UserDefaults.standard.bool(forKey: flagKey)
    }

    static var lastStage: String {
        UserDefaults.standard.string(forKey: stageKey) ?? "未知"
    }

    static func mark(_ stage: String) {
        UserDefaults.standard.set(true, forKey: flagKey)
        UserDefaults.standard.set(stage, forKey: stageKey)
    }

    static func finish() {
        UserDefaults.standard.set(false, forKey: flagKey)
    }
}
