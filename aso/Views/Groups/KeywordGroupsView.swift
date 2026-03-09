import SwiftUI
import SwiftData

struct KeywordGroupsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \KeywordGroup.createdAt) private var groups: [KeywordGroup]
    @Query(sort: \Keyword.createdAt) private var allKeywords: [Keyword]
    @State private var showingAddGroup = false
    @State private var newGroupName = ""
    @State private var newGroupColor = "blue"
    @State private var selectedGroup: KeywordGroup?

    var body: some View {
        HSplitView {
            // Groups list
            VStack(alignment: .leading, spacing: 0) {
                Text("Groups")
                    .font(.headline)
                    .padding()

                if groups.isEmpty {
                    Spacer()
                    EmptyStateView(
                        title: "No Groups",
                        subtitle: "Create groups to organize your keywords by strategy",
                        systemImage: "folder"
                    )
                    Spacer()
                } else {
                    List(groups, selection: $selectedGroup) { group in
                        HStack {
                            Circle()
                                .fill(colorFromString(group.color))
                                .frame(width: 10, height: 10)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(group.name)
                                    .fontWeight(.medium)
                                Text("\(group.keywords.count) keywords")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if group.isSmartGroup {
                                Image(systemName: "gearshape")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tag(group)
                        .contextMenu {
                            Button("Delete", role: .destructive) {
                                modelContext.delete(group)
                                try? modelContext.save()
                            }
                        }
                    }
                }
            }
            .frame(minWidth: 200, idealWidth: 250)

            // Group detail
            if let group = selectedGroup {
                groupDetail(group)
            } else {
                VStack {
                    Spacer()
                    EmptyStateView(
                        title: "No Group Selected",
                        subtitle: "Select a group to manage keywords",
                        systemImage: "folder"
                    )
                    Spacer()
                }
            }
        }
        .navigationTitle("Keyword Groups")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddGroup = true
                } label: {
                    Label("New Group", systemImage: "plus")
                }
            }

            ToolbarItem {
                Button {
                    createSmartGroups()
                } label: {
                    Label("Auto-Create Smart Groups", systemImage: "wand.and.stars")
                }
            }
        }
        .sheet(isPresented: $showingAddGroup) {
            addGroupSheet
        }
    }

    @ViewBuilder
    private func groupDetail(_ group: KeywordGroup) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Circle()
                    .fill(colorFromString(group.color))
                    .frame(width: 12, height: 12)
                Text(group.name)
                    .font(.headline)
                if group.isSmartGroup, let rule = group.smartRule {
                    Text("(\(rule))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()

            Divider()

            if group.keywords.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "No Keywords",
                    subtitle: "Use the buttons below to add keywords",
                    systemImage: "text.badge.plus"
                )
                Spacer()
            } else {
                List {
                    ForEach(group.keywords) { keyword in
                        HStack {
                            Text(keyword.keyword)
                            Spacer()
                            Text("\(keyword.searchResults.count) searches")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Button {
                                group.keywords.removeAll { $0.persistentModelID == keyword.persistentModelID }
                                try? modelContext.save()
                            } label: {
                                Image(systemName: "xmark.circle")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Divider()

            // Available keywords to add
            VStack(alignment: .leading, spacing: 4) {
                Text("Add Keywords")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                    .padding(.top, 8)

                let ungrouped = allKeywords.filter { kw in
                    !group.keywords.contains { $0.persistentModelID == kw.persistentModelID }
                }

                if ungrouped.isEmpty {
                    Text("All keywords are in this group")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(ungrouped) { keyword in
                                Button {
                                    group.keywords.append(keyword)
                                    try? modelContext.save()
                                } label: {
                                    Text("+ \(keyword.keyword)")
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 4))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                    }
                }
            }
        }
    }

    private var addGroupSheet: some View {
        VStack(spacing: 16) {
            Text("New Group")
                .font(.headline)

            TextField("Group Name", text: $newGroupName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 300)

            HStack(spacing: 8) {
                Text("Color:")
                ForEach(KeywordGroup.availableColors, id: \.self) { color in
                    Circle()
                        .fill(colorFromString(color))
                        .frame(width: 20, height: 20)
                        .overlay {
                            if newGroupColor == color {
                                Circle().stroke(.white, lineWidth: 2)
                            }
                        }
                        .onTapGesture { newGroupColor = color }
                }
            }

            HStack {
                Button("Cancel") {
                    showingAddGroup = false
                    newGroupName = ""
                }
                .keyboardShortcut(.cancelAction)

                Button("Create") {
                    let group = KeywordGroup(name: newGroupName, color: newGroupColor)
                    modelContext.insert(group)
                    try? modelContext.save()
                    showingAddGroup = false
                    newGroupName = ""
                }
                .keyboardShortcut(.defaultAction)
                .disabled(newGroupName.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 400)
    }

    private func createSmartGroups() {
        let smartGroupNames = groups.filter(\.isSmartGroup).map(\.name)

        if !smartGroupNames.contains("High Opportunity") {
            let group = KeywordGroup(name: "High Opportunity", color: "green", isSmartGroup: true, smartRule: "Opportunity >= 70")
            let matching = allKeywords.filter { kw in
                let latestResult = kw.searchResults.max(by: { $0.searchedAt < $1.searchedAt })
                guard let r = latestResult else { return false }
                let opp = Int(Double(r.popularityScore) * 0.6 + Double(100 - r.difficultyScore) * 0.4)
                return opp >= 70
            }
            group.keywords = matching
            modelContext.insert(group)
        }

        if !smartGroupNames.contains("Low Difficulty") {
            let group = KeywordGroup(name: "Low Difficulty", color: "blue", isSmartGroup: true, smartRule: "Difficulty < 30")
            let matching = allKeywords.filter { kw in
                let latestResult = kw.searchResults.max(by: { $0.searchedAt < $1.searchedAt })
                return (latestResult?.difficultyScore ?? 100) < 30
            }
            group.keywords = matching
            modelContext.insert(group)
        }

        if !smartGroupNames.contains("High Popularity") {
            let group = KeywordGroup(name: "High Popularity", color: "orange", isSmartGroup: true, smartRule: "Popularity >= 60")
            let matching = allKeywords.filter { kw in
                let latestResult = kw.searchResults.max(by: { $0.searchedAt < $1.searchedAt })
                return (latestResult?.popularityScore ?? 0) >= 60
            }
            group.keywords = matching
            modelContext.insert(group)
        }

        try? modelContext.save()
    }

    private func colorFromString(_ name: String) -> Color {
        switch name {
        case "red": .red
        case "green": .green
        case "orange": .orange
        case "purple": .purple
        case "pink": .pink
        case "yellow": .yellow
        case "indigo": .indigo
        case "mint": .mint
        case "teal": .teal
        default: .blue
        }
    }
}
