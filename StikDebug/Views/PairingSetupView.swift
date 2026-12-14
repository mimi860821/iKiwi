//
//  PairingSetupView.swift
//  iKiwi
//
//  First-run setup for the pairing file: pair this phone inside iKiwi (iOS 27 and
//  later), or import a file made elsewhere. Either way iKiwi starts using it at once,
//  so StikDebug no longer has to be installed just to hand the file over.
//

import SwiftUI

/// Whether the setup sheet was already offered during this app run (read and set
/// only from view code, on the main thread).
enum PairingSetupPrompt {
    static var offered = false
}

struct PairingSetupView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var pairing = OnDevicePairingService.shared
    @ObservedObject private var tunnel = TunnelManager.shared
    @State private var showImporter = false
    @State private var importError: String?
    @State private var hasPairingFile = PairingSetupView.pairingFileExists

    static var pairingFileExists: Bool {
        FileManager.default.fileExists(atPath: PairingFileStore.prepareURL().path)
    }

    var body: some View {
        NavigationStack {
            Form {
                if hasPairingFile {
                    Section {
                        Label("已設定配對檔", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                        if tunnel.isStarting {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text("正在連線…").foregroundStyle(.secondary)
                            }
                        }
                    } footer: {
                        Text("記得開啟 LocalDevVPN 並連上 Wi-Fi。重新配對或匯入會取代目前這份配對檔。")
                    }
                } else {
                    Section {
                        Text("iKiwi 需要一份這支手機的配對檔，才能模擬定位。直接在這裡完成即可，不需要另外安裝其他 App。")
                            .font(.subheadline)
                    }
                }

                Section {
                    NavigationLink {
                        OnDevicePairingView(service: pairing)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("在這支手機上配對")
                                Text(OnDevicePairingView.supportsOnDevicePairing
                                     ? "iOS 27 以上，不需要電腦（建議）"
                                     : "需要 iOS 27 以上，這支手機不支援")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "iphone.and.arrow.forward")
                        }
                    }

                    Button {
                        importError = nil
                        showImporter = true
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("匯入配對檔")
                                Text("用電腦或其他 App 產生的 .plist／.mobiledevicepairing")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "doc.badge.plus")
                        }
                    }
                } header: {
                    Text(hasPairingFile ? "重新設定" : "選一種方式")
                } footer: {
                    Text("配對檔等同「受信任的電腦」權限，請不要分享給別人。")
                }

                if let importError {
                    Section {
                        Label(importError, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("設定配對檔")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(hasPairingFile ? "完成" : "稍後") { dismiss() }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: PairingFileStore.supportedContentTypes,
                allowsMultipleSelection: false
            ) { result in
                importPairingFile(result)
            }
            .onReceive(NotificationCenter.default.publisher(for: .pairingFileImported)) { _ in
                hasPairingFile = Self.pairingFileExists
            }
        }
    }

    private func importPairingFile(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                try PairingFileStore.importFromPicker(url)
                NotificationCenter.default.post(name: .pairingFileImported, object: nil)
                TunnelManager.shared.restart()
                hasPairingFile = true
                dismiss()
            } catch {
                importError = "匯入失敗：\(error.localizedDescription)"
                LogManager.shared.addErrorLog("Failed to import pairing file: \(error.localizedDescription)")
            }
        case .failure(let error):
            importError = "匯入失敗：\(error.localizedDescription)"
        }
    }
}
