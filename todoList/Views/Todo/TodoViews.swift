import SwiftUI
import SwiftData
import PhotosUI
import Charts
import CoreTransferable
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct TodoHomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Item.startDate, order: .forward) private var items: [Item]

    @State private var viewMode: TodoViewMode
    @State private var searchText = ""
    @State private var selectedDate = Date()
    @State private var isAddingTask = false
    @State private var isShowingSummary = false
    @State private var isShowingOverdueBox = false
    @State private var editingTask: Item?

    init(initialViewMode: TodoViewMode = .list) {
        _viewMode = State(initialValue: initialViewMode)
    }

    private var calendar: Calendar { AppCalendars.beijing }

    private var tasksForSelectedDate: [Item] {
        items
            .filter { task in
                calendar.isDate(task.startDate, inSameDayAs: selectedDate) ||
                task.completedAt.map { calendar.isDate($0, inSameDayAs: selectedDate) } == true
            }
            .filter(matchesSearch)
    }

    private var unfinishedTasks: [Item] {
        tasksForSelectedDate.filter { !$0.isCompleted }
    }

    private var completedTasks: [Item] {
        tasksForSelectedDate.filter(\.isCompleted)
    }

    private var todayTasks: [Item] {
        items.filter { task in
            calendar.isDate(task.startDate, inSameDayAs: Date()) ||
            task.completedAt.map { calendar.isDate($0, inSameDayAs: Date()) } == true
        }
    }

    private var overdueTasks: [Item] {
        let todayStart = calendar.startOfDay(for: Date())
        return items
            .filter { !$0.isCompleted && calendar.startOfDay(for: $0.startDate) < todayStart }
            .filter(matchesSearch)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    dateStrip
                    modePicker

                    if tasksForSelectedDate.isEmpty {
                        EmptyTodoView(isSearching: !searchText.isEmpty) {
                            isAddingTask = true
                        }
                    } else if viewMode == .list {
                        taskList
                    } else {
                        timelineView
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(AppColors.groupedBackground)
            .navigationTitle("今日代办")
            .searchable(text: $searchText, prompt: "搜索标题或备注")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        withAnimation(.snappy) {
                            selectedDate = calendar.startOfDay(for: Date())
                        }
                    } label: {
                        Label("今天", systemImage: "calendar.day.timeline.left")
                    }
                }

                ToolbarItem(placement: .automatic) {
                    Button {
                        isShowingOverdueBox = true
                    } label: {
                        OverdueToolbarIcon(count: overdueTasks.count)
                    }
                    .disabled(overdueTasks.isEmpty)
                    .accessibilityLabel("逾期箱")
                }

                ToolbarItem(placement: .automatic) {
                    Button {
                        isShowingSummary = true
                    } label: {
                        Label("事情汇总", systemImage: "calendar")
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isAddingTask = true
                    } label: {
                        Label("添加", systemImage: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $isAddingTask) {
                AddTaskView(defaultDate: selectedDate) { draft in
                    addTask(from: draft)
                }
            }
            .sheet(isPresented: $isShowingSummary) {
                TodoSummaryView(items: items)
            }
            .sheet(isPresented: $isShowingOverdueBox) {
                OverdueTasksView(
                    tasks: overdueTasks,
                    onToggle: toggleTask,
                    onDelete: deleteTask,
                    onEdit: editTask
                )
            }
            .sheet(item: $editingTask) { task in
                EditTaskView(task: task) {
                    selectedDate = task.startDate
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(selectedDate, format: .dateTime.month().day().weekday(.wide))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text(summaryTitle)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                }

                Spacer()

                ProgressRing(progress: completionProgress)
                    .frame(width: 58, height: 58)
                    .accessibilityLabel("完成进度")
            }

            HStack(spacing: 10) {
                StatPill(title: "今日", value: "\(todayTasks.count)", color: .teal)
                StatPill(title: "待完成", value: "\(unfinishedTasks.count)", color: .orange)
                StatPill(title: "逾期", value: "\(overdueTasks.count)", color: .red)
            }
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var summaryTitle: String {
        if tasksForSelectedDate.isEmpty {
            return calendar.isDate(selectedDate, inSameDayAs: Date()) ? "今天还没有安排" : "这天还没有安排"
        }
        if unfinishedTasks.isEmpty {
            return "这天的事情都完成了"
        }
        return "还有 \(unfinishedTasks.count) 件事待完成"
    }

    private var completionProgress: Double {
        guard !tasksForSelectedDate.isEmpty else { return 0 }
        return Double(completedTasks.count) / Double(tasksForSelectedDate.count)
    }

    private var dateStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(dateRange, id: \.self) { date in
                    Button {
                        withAnimation(.snappy) {
                            selectedDate = date
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Text(date, format: .dateTime.weekday(.abbreviated))
                                .font(.caption.weight(.medium))
                            Text(date, format: .dateTime.day())
                                .font(.headline.weight(.bold))
                        }
                        .frame(width: 52, height: 66)
                        .foregroundStyle(calendar.isDate(date, inSameDayAs: selectedDate) ? .white : .primary)
                        .background(dateBackground(for: date))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var dateRange: [Date] {
        let today = calendar.startOfDay(for: Date())
        return (-3...10).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: today)
        }
    }

    @ViewBuilder
    private func dateBackground(for date: Date) -> some View {
        if calendar.isDate(date, inSameDayAs: selectedDate) {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.teal)
        } else if calendar.isDate(date, inSameDayAs: Date()) {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.teal.opacity(0.12))
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.background)
        }
    }

    private var modePicker: some View {
        Picker("视图", selection: $viewMode) {
            Label("列表", systemImage: "list.bullet").tag(TodoViewMode.list)
            Label("时间段", systemImage: "clock").tag(TodoViewMode.timeline)
        }
        .pickerStyle(.segmented)
    }

    private var taskList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(calendar.isDate(selectedDate, inSameDayAs: Date()) ? "今天" : "这天") \(tasksForSelectedDate.count) 件事项")
                .font(.headline)
                .foregroundStyle(.secondary)

            ForEach(tasksForSelectedDate) { task in
                TodoTaskRow(
                    task: task,
                    isDimmed: task.isCompleted,
                    onToggle: toggleTask,
                    onDelete: deleteTask,
                    onEdit: editTask
                )
            }
        }
    }

    private var timelineView: some View {
        TimelineScheduleView(
            tasks: tasksForSelectedDate,
            onToggle: toggleTask,
            onDelete: deleteTask,
            onEdit: editTask
        )
    }

    private func matchesSearch(_ task: Item) -> Bool {
        searchText.isEmpty ||
        task.title.localizedStandardContains(searchText) ||
        task.notes.localizedStandardContains(searchText)
    }

    private func addTask(from draft: TaskDraft) {
        let newTask = Item(
            title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            startDate: draft.startDate,
            endDate: draft.hasEndDate ? draft.endDate : nil,
            reminderDate: draft.hasReminder ? draft.reminderDate : nil,
            priority: draft.priority,
            imageData: draft.imageData
        )
        modelContext.insert(newTask)
        selectedDate = draft.startDate
    }

    private func toggleTask(_ task: Item) {
        withAnimation(.snappy) {
            task.isCompleted.toggle()
            task.completedAt = task.isCompleted ? Date() : nil
        }
    }

    private func deleteTask(_ task: Item) {
        withAnimation(.snappy) {
            modelContext.delete(task)
        }
    }

    private func editTask(_ task: Item) {
        editingTask = task
    }
}

#Preview("待办列表") {
    TodoHomeView(initialViewMode: .list)
        .modelContainer(PreviewData.container)
}

#Preview("待办时间段") {
    TodoHomeView(initialViewMode: .timeline)
        .modelContainer(PreviewData.container)
}


struct OverdueToolbarIcon: View {
    let count: Int

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: "tray.full.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(count > 0 ? .red : .secondary)

            if count > 0 {
                Text("\(count)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(minWidth: 16, minHeight: 16)
                    .padding(2)
                    .background(.red, in: Circle())
                    .offset(x: 9, y: -9)
            }
        }
        .frame(width: 32, height: 32)
    }
}

struct OverdueTasksView: View {
    @Environment(\.dismiss) private var dismiss

    let tasks: [Item]
    let onToggle: (Item) -> Void
    let onDelete: (Item) -> Void
    let onEdit: (Item) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if tasks.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "checkmark.seal")
                                .font(.system(size: 40, weight: .semibold))
                                .foregroundStyle(.teal)
                            Text("没有逾期事项")
                                .font(.headline)
                            Text("过去未完成的事情会出现在这里。")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(28)
                        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    } else {
                        Text("共 \(tasks.count) 件逾期事项")
                            .font(.headline)
                            .foregroundStyle(.secondary)

                        ForEach(tasks) { task in
                            TodoTaskRow(
                                task: task,
                                isDimmed: false,
                                onToggle: onToggle,
                                onDelete: onDelete,
                                onEdit: onEdit
                            )
                        }
                    }
                }
                .padding(18)
            }
            .background(AppColors.groupedBackground)
            .navigationTitle("逾期箱")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct TimelineScheduleView: View {
    let tasks: [Item]
    let onToggle: (Item) -> Void
    let onDelete: (Item) -> Void
    let onEdit: (Item) -> Void

    private let hourHeight: CGFloat = 72
    private let labelWidth: CGFloat = 58
    private var calendar: Calendar { AppCalendars.beijing }

    var body: some View {
        ZStack(alignment: .topLeading) {
            hourGrid

            ForEach(tasks) { task in
                TimelineTaskBlock(
                    task: task,
                    onToggle: onToggle,
                    onDelete: onDelete,
                    onEdit: onEdit
                )
                    .frame(height: blockHeight(for: task))
                    .padding(.leading, labelWidth)
                    .padding(.trailing, 10)
                    .offset(y: blockOffset(for: task))
            }
        }
        .frame(height: hourHeight * 24, alignment: .top)
        .padding(.vertical, 8)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var hourGrid: some View {
        VStack(spacing: 0) {
            ForEach(0...24, id: \.self) { hour in
                HStack(alignment: .top, spacing: 10) {
                    Text(String(format: "%02d:00", hour))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: labelWidth - 14, alignment: .trailing)
                        .padding(.top, -7)

                    Rectangle()
                        .fill(.secondary.opacity(hour == 0 || hour == 24 ? 0.24 : 0.12))
                        .frame(height: 1)
                        .padding(.trailing, 10)
                }
                .frame(height: hour == 24 ? 1 : hourHeight, alignment: .top)
            }
        }
    }

    private func blockOffset(for task: Item) -> CGFloat {
        CGFloat(minutesFromStartOfDay(task.startDate)) / 60 * hourHeight
    }

    private func blockHeight(for task: Item) -> CGFloat {
        let startMinute = minutesFromStartOfDay(task.startDate)
        let fallbackEnd = calendar.date(byAdding: .hour, value: 1, to: task.startDate) ?? task.startDate
        let endMinute = minutesFromStartOfDay(task.endDate ?? fallbackEnd)
        let duration = max(15, endMinute - startMinute)
        return max(36, CGFloat(duration) / 60 * hourHeight)
    }

    private func minutesFromStartOfDay(_ date: Date) -> Int {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let hour = min(max(components.hour ?? 0, 0), 23)
        let minute = min(max(components.minute ?? 0, 0), 59)
        return hour * 60 + minute
    }
}

struct TimelineTaskBlock: View {
    let task: Item
    let onToggle: (Item) -> Void
    let onDelete: (Item) -> Void
    let onEdit: (Item) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Button {
                onToggle(task)
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.subheadline.weight(.bold))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)

                Text(timeText)
                    .font(.caption2.weight(.medium))
                    .monospacedDigit()
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            if task.imageData != nil {
                Image(systemName: "photo.fill")
                    .font(.caption.weight(.bold))
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(blockColor.gradient, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .opacity(task.isCompleted ? 0.55 : 1)
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onTapGesture {
            onEdit(task)
        }
        .contextMenu {
            Button("编辑") {
                onEdit(task)
            }

            Button(task.isCompleted ? "标记为未完成" : "标记为完成") {
                onToggle(task)
            }

            Button(role: .destructive) {
                onDelete(task)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private var timeText: String {
        let start = task.startDate.formatted(date: .omitted, time: .shortened)
        let end = (task.endDate ?? task.startDate.addingTimeInterval(3600)).formatted(date: .omitted, time: .shortened)
        return "\(start) - \(end)"
    }

    private var blockColor: Color {
        switch task.priority {
        case 3: return .red
        case 2: return .orange
        default: return .teal
        }
    }
}

struct TodoTaskRow: View {
    let task: Item
    let isDimmed: Bool
    let onToggle: (Item) -> Void
    let onDelete: (Item) -> Void
    let onEdit: (Item) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                onToggle(task)
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(task.isCompleted ? .teal : priorityColor)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(task.title)
                        .font(.body.weight(.semibold))
                        .strikethrough(task.isCompleted)
                        .foregroundStyle(isDimmed ? .secondary : .primary)
                        .lineLimit(2)

                    Spacer(minLength: 8)

                    Text(task.startDate, format: .dateTime.hour().minute())
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                if !task.notes.isEmpty {
                    Text(task.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if let imageData = task.imageData {
                    TaskImageThumbnail(imageData: imageData, height: 92)
                }

                HStack(spacing: 8) {
                    Label(priorityTitle, systemImage: "flag.fill")
                        .foregroundStyle(priorityColor)

                    if task.reminderDate != nil {
                        Label("提醒", systemImage: "bell.fill")
                            .foregroundStyle(.orange)
                    }

                    if let overdueDays {
                        Label("逾期 \(overdueDays) 天", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }

                    if let endDate = task.endDate {
                        HStack(spacing: 3) {
                            Image(systemName: "arrow.right")
                            Text(endDate, format: .dateTime.hour().minute())
                        }
                        .foregroundStyle(.secondary)
                    }
                }
                .font(.caption.weight(.medium))
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onTapGesture {
            onEdit(task)
        }
        .contextMenu {
            Button("编辑") {
                onEdit(task)
            }

            Button(task.isCompleted ? "标记为未完成" : "标记为完成") {
                onToggle(task)
            }

            Button(role: .destructive) {
                onDelete(task)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                onDelete(task)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private var overdueDays: Int? {
        let calendar = AppCalendars.beijing
        let startDay = calendar.startOfDay(for: task.startDate)
        let referenceDate = task.completedAt ?? Date()
        let referenceDay = calendar.startOfDay(for: referenceDate)
        guard referenceDay > startDay,
              let days = calendar.dateComponents([.day], from: startDay, to: referenceDay).day,
              days > 0 else {
            return nil
        }
        return days
    }

    private var priorityTitle: String {
        switch task.priority {
        case 3: return "高"
        case 2: return "中"
        default: return "低"
        }
    }

    private var priorityColor: Color {
        switch task.priority {
        case 3: return .red
        case 2: return .orange
        default: return .teal
        }
    }
}

struct TaskImagePickerSection: View {
    @Binding var imageData: Data?
    @Binding var selectedPhoto: PhotosPickerItem?

    var body: some View {
        Section("图片") {
            if let imageData {
                TaskImageThumbnail(imageData: imageData, height: 160)

                Button(role: .destructive) {
                    self.imageData = nil
                    selectedPhoto = nil
                } label: {
                    Label("移除图片", systemImage: "trash")
                }
            }

            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Label(imageData == nil ? "添加图片" : "更换图片", systemImage: "photo.badge.plus")
            }
        }
        .onChange(of: selectedPhoto) { _, newItem in
            guard let newItem else { return }
            Task {
                await loadImageData(from: newItem)
            }
        }
    }

    private func loadImageData(from item: PhotosPickerItem) async {
        do {
            if let pickedImage = try await item.loadTransferable(type: PickedImageData.self) {
                imageData = pickedImage.data
            }
        } catch {
            imageData = nil
        }
    }
}

struct TaskImageThumbnail: View {
    let imageData: Data
    let height: CGFloat

    var body: some View {
        Group {
#if canImport(UIKit)
            if let image = UIImage(data: imageData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder
            }
#elseif canImport(AppKit)
            if let image = NSImage(data: imageData) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder
            }
#else
            placeholder
#endif
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.secondary.opacity(0.16), lineWidth: 1)
        }
    }

    private var placeholder: some View {
        Rectangle()
            .fill(.secondary.opacity(0.12))
            .overlay {
                Image(systemName: "photo")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
    }
}


struct AddTaskView: View {
    @Environment(\.dismiss) private var dismiss

    let defaultDate: Date
    let onSave: (TaskDraft) -> Void

    @State private var title = ""
    @State private var notes = ""
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var reminderDate: Date
    @State private var hasEndDate = false
    @State private var hasReminder = false
    @State private var priority = 1
    @State private var imageData: Data?
    @State private var selectedPhoto: PhotosPickerItem?

    init(defaultDate: Date, onSave: @escaping (TaskDraft) -> Void) {
        self.defaultDate = defaultDate
        self.onSave = onSave
        _startDate = State(initialValue: defaultDate)
        _endDate = State(
            initialValue: AppCalendars.beijing.date(byAdding: .hour, value: 1, to: defaultDate) ?? defaultDate
        )
        _reminderDate = State(initialValue: defaultDate)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("事项") {
                    TextField("例如：完成周报", text: $title)
                    TextField("备注", text: $notes, axis: .vertical)
                        .lineLimit(3...5)
                }

                Section("时间") {
                    DatePicker(
                        "开始",
                        selection: $startDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )

                    Toggle("结束时间", isOn: $hasEndDate)
                    if hasEndDate {
                        DatePicker(
                            "结束",
                            selection: $endDate,
                            in: startDate...,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }

                    Toggle("提醒", isOn: $hasReminder)
                    if hasReminder {
                        DatePicker(
                            "提醒时间",
                            selection: $reminderDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }
                }

                TaskImagePickerSection(imageData: $imageData, selectedPhoto: $selectedPhoto)

                Section("优先级") {
                    Picker("优先级", selection: $priority) {
                        Text("低").tag(1)
                        Text("中").tag(2)
                        Text("高").tag(3)
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("添加代办")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        onSave(TaskDraft(
            title: title,
            notes: notes,
            startDate: startDate,
            endDate: endDate,
            reminderDate: reminderDate,
            hasEndDate: hasEndDate,
            hasReminder: hasReminder,
            priority: priority,
            imageData: imageData
        ))
        dismiss()
    }

}


struct EditTaskView: View {
    @Environment(\.dismiss) private var dismiss

    let task: Item
    let onSave: () -> Void

    @State private var title: String
    @State private var notes: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var reminderDate: Date
    @State private var hasEndDate: Bool
    @State private var hasReminder: Bool
    @State private var priority: Int
    @State private var isCompleted: Bool
    @State private var imageData: Data?
    @State private var selectedPhoto: PhotosPickerItem?

    init(task: Item, onSave: @escaping () -> Void) {
        self.task = task
        self.onSave = onSave
        _title = State(initialValue: task.title)
        _notes = State(initialValue: task.notes)
        _startDate = State(initialValue: task.startDate)
        _endDate = State(
            initialValue: task.endDate
                ?? AppCalendars.beijing.date(byAdding: .hour, value: 1, to: task.startDate)
                ?? task.startDate
        )
        _reminderDate = State(initialValue: task.reminderDate ?? task.startDate)
        _hasEndDate = State(initialValue: task.endDate != nil)
        _hasReminder = State(initialValue: task.reminderDate != nil)
        _priority = State(initialValue: task.priority)
        _isCompleted = State(initialValue: task.isCompleted)
        _imageData = State(initialValue: task.imageData)
        _selectedPhoto = State(initialValue: nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("事项") {
                    TextField("例如：完成周报", text: $title)
                    TextField("备注", text: $notes, axis: .vertical)
                        .lineLimit(3...5)
                    Toggle("已完成", isOn: $isCompleted)
                }

                Section("时间") {
                    DatePicker(
                        "开始",
                        selection: $startDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )

                    Toggle("结束时间", isOn: $hasEndDate)
                    if hasEndDate {
                        DatePicker(
                            "结束",
                            selection: $endDate,
                            in: startDate...,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }

                    Toggle("提醒", isOn: $hasReminder)
                    if hasReminder {
                        DatePicker(
                            "提醒时间",
                            selection: $reminderDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }
                }

                TaskImagePickerSection(imageData: $imageData, selectedPhoto: $selectedPhoto)

                Section("优先级") {
                    Picker("优先级", selection: $priority) {
                        Text("低").tag(1)
                        Text("中").tag(2)
                        Text("高").tag(3)
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("编辑代办")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        task.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        task.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        task.startDate = startDate
        task.endDate = hasEndDate ? endDate : nil
        task.reminderDate = hasReminder ? reminderDate : nil
        task.priority = priority
        task.imageData = imageData
        task.isCompleted = isCompleted
        task.completedAt = isCompleted ? (task.completedAt ?? Date()) : nil
        onSave()
        dismiss()
    }
}


struct TodoSummaryView: View {
    @Environment(\.dismiss) private var dismiss

    let items: [Item]

    @State private var displayedMonth = Date()
    @State private var selectedDate = Date()
    @State private var scope: SummaryScope = .month

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)
    private var calendar: Calendar { AppCalendars.beijing }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Picker("范围", selection: $scope) {
                        Text("月").tag(SummaryScope.month)
                        Text("年").tag(SummaryScope.year)
                    }
                    .pickerStyle(.segmented)

                    if scope == .month {
                        monthControls
                        weekdayHeader
                        monthGrid
                        selectedDayTasks
                    } else {
                        yearControls
                        yearGrid
                    }
                }
                .padding(18)
            }
            .background(AppColors.groupedBackground)
            .navigationTitle("事情汇总")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var monthControls: some View {
        HStack {
            Button {
                moveMonth(-1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.bordered)

            Spacer()

            Text(displayedMonth, format: .dateTime.year().month(.wide))
                .font(.title3.weight(.bold))

            Spacer()

            Button {
                moveMonth(1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.bordered)
        }
    }

    private var yearControls: some View {
        HStack {
            Button {
                moveYear(-1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(.bordered)

            Spacer()

            Text(displayedMonth, format: .dateTime.year())
                .font(.title3.weight(.bold))

            Spacer()

            Button {
                moveYear(1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.bordered)
        }
    }

    private var weekdayHeader: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(calendar.shortWeekdaySymbols, id: \.self) { symbol in
                Text(symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var monthGrid: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(monthDays.indices, id: \.self) { index in
                if let date = monthDays[index] {
                    DayCell(
                        date: date,
                        isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                        isToday: calendar.isDate(date, inSameDayAs: Date()),
                        totalCount: tasks(on: date).count,
                        completedCount: tasks(on: date).filter(\.isCompleted).count
                    ) {
                        selectedDate = date
                    }
                } else {
                    Color.clear
                        .frame(height: 58)
                }
            }
        }
    }

    private var selectedDayTasks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(selectedDate, format: .dateTime.month().day().weekday(.wide))
                .font(.headline)

            let dayTasks = tasks(on: selectedDate)
            if dayTasks.isEmpty {
                Text("这天没有记录事项")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            } else {
                ForEach(dayTasks) { task in
                    HStack(spacing: 10) {
                        Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(task.isCompleted ? .teal : .secondary)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(task.title)
                                .font(.body.weight(.semibold))
                            Text(task.startDate, format: .dateTime.hour().minute())
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }

    private var yearGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(1...12, id: \.self) { month in
                let date = dateForMonth(month)
                let monthTasks = tasks(inMonth: date)
                Button {
                    displayedMonth = date
                    selectedDate = date
                    scope = .month
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(date, format: .dateTime.month(.wide))
                            .font(.headline)
                            .foregroundStyle(.primary)

                        HStack(spacing: 12) {
                            Label("\(monthTasks.count)", systemImage: "list.bullet")
                            Label("\(monthTasks.filter(\.isCompleted).count)", systemImage: "checkmark")
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var monthDays: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: displayedMonth),
              let dayRange = calendar.range(of: .day, in: .month, for: displayedMonth) else {
            return []
        }

        let firstWeekday = calendar.component(.weekday, from: interval.start)
        let leadingSpaces = (firstWeekday - calendar.firstWeekday + 7) % 7
        let dates = dayRange.compactMap { day -> Date? in
            calendar.date(byAdding: .day, value: day - 1, to: interval.start)
        }

        return Array(repeating: nil, count: leadingSpaces) + dates
    }

    private func tasks(on date: Date) -> [Item] {
        items.filter { calendar.isDate($0.startDate, inSameDayAs: date) }
    }

    private func tasks(inMonth date: Date) -> [Item] {
        guard let interval = calendar.dateInterval(of: .month, for: date) else { return [] }
        return items.filter { interval.contains($0.startDate) }
    }

    private func moveMonth(_ value: Int) {
        displayedMonth = calendar.date(byAdding: .month, value: value, to: displayedMonth) ?? displayedMonth
    }

    private func moveYear(_ value: Int) {
        displayedMonth = calendar.date(byAdding: .year, value: value, to: displayedMonth) ?? displayedMonth
    }

    private func dateForMonth(_ month: Int) -> Date {
        let year = calendar.component(.year, from: displayedMonth)
        return calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? displayedMonth
    }
}
