//
//  ToolsView.swift
//  StikDebug
//
//  Created by Stephen on 2/23/26.
//

import SwiftUI

struct ToolsView: View {
    /// The app opens straight into the location simulator; Back returns to this list,
    /// where the JIT / Tools / Settings tab bar is available again.
    @State private var path: [AppFeature] = [.location]
    @State private var showAdvanced = false

    private func toolRow(_ tool: AppFeature) -> some View {
        NavigationLink(value: tool) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tool.toolTitle)
                    Text(tool.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: tool.systemImage)
            }
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    ForEach(AppFeature.primaryTools) { tool in
                        toolRow(tool)
                    }
                }

                Section {
                    DisclosureGroup("進階", isExpanded: $showAdvanced) {
                        ForEach(AppFeature.advancedTools) { tool in
                            toolRow(tool)
                        }
                    }
                } footer: {
                    Text("進階工具大多用不到，需要時再展開。")
                }
            }
            .navigationTitle("工具")
            .navigationDestination(for: AppFeature.self) { feature in
                feature.destination
                    .toolbar(feature == .location ? .hidden : .automatic, for: .tabBar)
            }
        }
    }
}
