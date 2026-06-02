import SwiftUI
import SwiftData
import EventKit

struct ResearchCalendarView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ResearchTask.deadline) private var tasks: [ResearchTask]
    @State private var selectedDate = Date()
    @State private var ekStore = EKEventStore()
    @State private var calendarAccessGranted = false
    @State private var showExportAlert = false
    @State private var exportMessage = ""

    // タスクを月ごとにグループ
    private var tasksWithDeadline: [ResearchTask] {
        tasks.filter { $0.deadline != nil && $0.status != .done }
    }

    private var tasksByDate: [Date: [ResearchTask]] {
        Dictionary(grouping: tasksWithDeadline) { task in
            Calendar.current.startOfDay(for: task.deadline!)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // カレンダーグリッド
                CalendarGrid(selectedDate: $selectedDate, markedDates: Set(tasksByDate.keys))
                    .padding(.horizontal)

                Divider()

                // 選択日のタスク
                let dayTasks = tasksByDate[Calendar.current.startOfDay(for: selectedDate)] ?? []
                VStack(alignment: .leading, spacing: 8) {
                    Text(selectedDate.formatted(date: .complete, time: .omitted))
                        .font(.headline)
                        .padding(.horizontal)

                    if dayTasks.isEmpty {
                        Text("この日の締切はありません")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                    } else {
                        ForEach(dayTasks) { task in
                            HStack {
                                Image(systemName: task.status.icon)
                                    .foregroundStyle(.secondary)
                                VStack(alignment: .leading) {
                                    Text(task.title)
                                    if let project = task.project {
                                        Text(project.title)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                PriorityBadge(priority: task.priority)
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                Divider()

                // 近日締切一覧
                VStack(alignment: .leading) {
                    Text("近日の締切")
                        .font(.headline)
                        .padding(.horizontal)
                    ForEach(upcomingTasks) { task in
                        HStack {
                            Text(task.deadline!.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 80, alignment: .leading)
                            Text(task.title)
                            Spacer()
                            if let project = task.project {
                                Text(project.title)
                                    .font(.caption)
                                    .foregroundStyle(.blue)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("カレンダー")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Task { await exportToCalendar() }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
        .alert("カレンダーに書き出し", isPresented: $showExportAlert) {
            Button("OK") {}
        } message: {
            Text(exportMessage)
        }
    }

    private var upcomingTasks: [ResearchTask] {
        let future = Calendar.current.date(byAdding: .day, value: 30, to: Date())!
        return tasksWithDeadline
            .filter { $0.deadline! >= Date() && $0.deadline! <= future }
            .sorted { $0.deadline! < $1.deadline! }
            .prefix(10)
            .map { $0 }
    }

    private func exportToCalendar() async {
        do {
            if #available(iOS 17.0, *) {
                try await ekStore.requestFullAccessToEvents()
            } else {
                try await ekStore.requestAccess(to: .event)
            }
        } catch {
            exportMessage = "カレンダーへのアクセスが拒否されました"
            showExportAlert = true
            return
        }

        var count = 0
        for task in tasksWithDeadline {
            guard let deadline = task.deadline else { continue }
            let event = EKEvent(eventStore: ekStore)
            event.title = "【ScholarKit】\(task.title)"
            event.startDate = deadline
            event.endDate = deadline
            event.isAllDay = true
            if let cal = ekStore.defaultCalendarForNewEvents {
                event.calendar = cal
                try? ekStore.save(event, span: .thisEvent)
                count += 1
            }
        }
        exportMessage = "\(count)件のタスクをカレンダーに書き出しました"
        showExportAlert = true
    }
}

// シンプルなカレンダーグリッド
struct CalendarGrid: View {
    @Binding var selectedDate: Date
    let markedDates: Set<Date>

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)
    private let weekdays = ["日", "月", "火", "水", "木", "金", "土"]

    private var monthDates: [Date?] {
        let comps = calendar.dateComponents([.year, .month], from: selectedDate)
        guard let firstDay = calendar.date(from: comps) else { return [] }
        let weekday = calendar.component(.weekday, from: firstDay) - 1
        let range = calendar.range(of: .day, in: .month, for: firstDay)!
        var dates: [Date?] = Array(repeating: nil, count: weekday)
        for day in 1...range.count {
            dates.append(calendar.date(byAdding: .day, value: day - 1, to: firstDay))
        }
        return dates
    }

    var body: some View {
        VStack(spacing: 8) {
            // ヘッダー
            HStack {
                Button { changeMonth(-1) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(selectedDate.formatted(.dateTime.year().month()))
                    .font(.headline)
                Spacer()
                Button { changeMonth(1) } label: { Image(systemName: "chevron.right") }
            }

            // 曜日
            LazyVGrid(columns: columns) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day).font(.caption).foregroundStyle(.secondary)
                }
            }

            // 日付
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(monthDates.enumerated()), id: \.offset) { _, date in
                    if let date {
                        let isToday = calendar.isDateInToday(date)
                        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                        let isMarked = markedDates.contains(calendar.startOfDay(for: date))
                        Button { selectedDate = date } label: {
                            ZStack {
                                Circle()
                                    .fill(isSelected ? Color.blue : isToday ? Color.blue.opacity(0.1) : Color.clear)
                                    .frame(width: 32, height: 32)
                                Text("\(calendar.component(.day, from: date))")
                                    .font(.callout)
                                    .foregroundStyle(isSelected ? .white : .primary)
                                if isMarked {
                                    Circle().fill(Color.red).frame(width: 4, height: 4)
                                        .offset(x: 10, y: 10)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(height: 32)
                    }
                }
            }
        }
    }

    private func changeMonth(_ delta: Int) {
        if let newDate = calendar.date(byAdding: .month, value: delta, to: selectedDate) {
            selectedDate = newDate
        }
    }
}
