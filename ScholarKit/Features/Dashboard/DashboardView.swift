import SwiftUI
import SwiftData

struct DashboardView: View {
    @Query(sort: \ResearchTask.deadline) private var allTasks: [ResearchTask]
    @Query(sort: \ResearchProject.createdAt) private var projects: [ResearchProject]
    @Query(sort: \ArchiveItem.createdAt, order: .reverse) private var archiveItems: [ArchiveItem]
    @Query(sort: \VoiceMemoItem.createdAt, order: .reverse) private var voiceMemos: [VoiceMemoItem]
    @Query(sort: \Memo.updatedAt, order: .reverse) private var memos: [Memo]

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 5 && hour < 12 {
            return "おはようございます"
        } else if hour >= 12 && hour < 18 {
            return "こんにちは"
        } else {
            return "こんばんは"
        }
    }

    private var nearDeadlineTasks: [ResearchTask] {
        let now = Date()
        let limit = Calendar.current.date(byAdding: .day, value: 7, to: now) ?? now
        return allTasks.filter { task in
            guard task.status != .done, let deadline = task.deadline else { return false }
            return deadline >= now && deadline <= limit
        }.sorted { lhs, rhs in
            (lhs.deadline ?? .distantFuture) < (rhs.deadline ?? .distantFuture)
        }
    }

    private var unprocessedMemos: [VoiceMemoItem] {
        voiceMemos.filter { $0.transcript.isEmpty }
    }

    private var recentArchiveItems: [ArchiveItem] {
        Array(archiveItems.prefix(5))
    }

    private var recentMemos: [Memo] {
        Array(memos.prefix(3))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {

                // MARK: ヘッダー
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(greeting)")
                        .font(.system(size: 24, weight: .bold))
                    Text("今日: \(Date().formatted(date: .long, time: .omitted))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    LinearGradient(
                        colors: [Color.skNavy, Color.skTeal],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 12)
                )
                .foregroundStyle(.white)

                // MARK: 締切間近
                if !nearDeadlineTasks.isEmpty {
                    DashboardSection(title: "締切間近（7日以内）", icon: "exclamationmark.circle.fill", iconColor: .red) {
                        VStack(spacing: 0) {
                            ForEach(nearDeadlineTasks) { task in
                                DeadlineTaskRow(task: task)
                            }
                        }
                        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
                    }
                }

                // MARK: プロジェクト進捗
                if !projects.isEmpty {
                    DashboardSection(title: "プロジェクト進捗", icon: "chart.bar.fill", iconColor: .skBlue) {
                        VStack(spacing: 10) {
                            ForEach(projects) { project in
                                ProjectProgressRow(project: project)
                            }
                        }
                    }
                }

                // MARK: 最近の資料
                if !recentArchiveItems.isEmpty {
                    DashboardSection(title: "最近追加した資料（直近5件）", icon: "tray.full.fill", iconColor: .skAmber) {
                        VStack(spacing: 0) {
                            ForEach(recentArchiveItems) { item in
                                NavigationLink(destination: ArchiveDetailView(item: item)) {
                                    DashboardArchiveRow(item: item)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
                    }
                }

                // MARK: 未処理ボイスメモ
                if !unprocessedMemos.isEmpty {
                    DashboardSection(title: "未処理ボイスメモ（transcript空）", icon: "mic.fill", iconColor: .skRose) {
                        VStack(spacing: 0) {
                            ForEach(unprocessedMemos) { memo in
                                DashboardVoiceMemoRow(memo: memo)
                            }
                        }
                        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
                    }
                }

                // MARK: 最近のメモ
                if !recentMemos.isEmpty {
                    DashboardSection(title: "最近のメモ（直近3件）", icon: "note.text", iconColor: .skTeal) {
                        VStack(spacing: 0) {
                            ForEach(recentMemos) { memo in
                                NavigationLink(destination: MemoEditorView(memo: memo)) {
                                    DashboardMemoRow(memo: memo)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(Color.skGrouped)
        .navigationTitle("ダッシュボード")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Section wrapper

private struct DashboardSection<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    let content: Content

    init(title: String, icon: String, iconColor: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundStyle(iconColor)
                    .font(.system(size: 14, weight: .semibold))
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
            }
            content
        }
    }
}

// MARK: - Row components

private struct DeadlineTaskRow: View {
    let task: ResearchTask

    private var daysLeft: Int? {
        guard let deadline = task.deadline else { return nil }
        return Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: deadline)).day
    }

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(priorityColor)
                .frame(width: 8, height: 8)
            Text(task.title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer()
            if let days = daysLeft {
                Text(days == 0 ? "今日" : "あと\(days)日")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(days <= 1 ? .red : days <= 3 ? .orange : .secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private var priorityColor: Color {
        switch task.priority {
        case .high:   return .skRose
        case .medium: return .skAmber
        case .low:    return .skSlate
        }
    }
}

private struct ProjectProgressRow: View {
    let project: ResearchProject

    private var totalTasks: Int { project.tasks.count }
    private var doneTasks: Int  { project.tasks.filter { $0.status == .done }.count }
    private var progress: Double {
        totalTasks == 0 ? 0 : Double(doneTasks) / Double(totalTasks)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(project.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer()
                Text("\(doneTasks)/\(totalTasks) tasks")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.skLine)
                        .frame(height: 8)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(projectColor)
                        .frame(width: geo.size.width * progress, height: 8)
                }
            }
            .frame(height: 8)
        }
        .padding(12)
        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.skLine, lineWidth: 1))
    }

    private var projectColor: Color {
        Color(hex: project.colorHex) ?? .skBlue
    }
}

private struct DashboardArchiveRow: View {
    let item: ArchiveItem

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.type.icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(item.type.color)
                .frame(width: 28, height: 28)
                .background(item.type.color.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if !item.author.isEmpty || !item.publishedYear.isEmpty {
                    Text([item.author, item.publishedYear].filter { !$0.isEmpty }.joined(separator: "  "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

private struct DashboardVoiceMemoRow: View {
    let memo: VoiceMemoItem

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "mic.circle.fill")
                .font(.system(size: 20))
                .foregroundStyle(Color.skRose)
            VStack(alignment: .leading, spacing: 2) {
                Text(memo.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(durationText(memo.duration))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(memo.createdAt.formatted(date: .abbreviated, time: .omitted))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private func durationText(_ seconds: Double) -> String {
        guard seconds > 0 else { return "-- 秒" }
        let s = Int(seconds)
        if s < 60 { return "\(s) 秒" }
        return "\(s / 60) 分 \(s % 60) 秒"
    }
}

private struct DashboardMemoRow: View {
    let memo: Memo

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: memo.isPinned ? "pin.fill" : "note.text")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(memo.isPinned ? Color.skAmber : Color.skTeal)
                .frame(width: 28, height: 28)
                .background((memo.isPinned ? Color.skAmber : Color.skTeal).opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
            VStack(alignment: .leading, spacing: 2) {
                Text(memo.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(memo.content.isEmpty ? memo.updatedAt.formatted(date: .abbreviated, time: .shortened) : String(memo.content.prefix(50)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

// MARK: - Color hex extension (local, to avoid duplication guard)

private extension Color {
    init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if h.hasPrefix("#") { h = String(h.dropFirst()) }
        guard h.count == 6, let value = UInt64(h, radix: 16) else { return nil }
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8)  & 0xFF) / 255
        let b = Double( value        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
