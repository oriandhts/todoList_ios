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

struct FitnessHomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutRecord.date, order: .reverse) private var workouts: [WorkoutRecord]
    @Query(sort: \BodyWeightRecord.date, order: .forward) private var weightRecords: [BodyWeightRecord]
    @Query(sort: \MealRecord.date, order: .reverse) private var meals: [MealRecord]

    @State private var isAddingWorkout = false
    @State private var isAddingWeight = false
    @State private var isAddingMeal = false
    @State private var isShowingCalendar = false

    private var calendar: Calendar { AppCalendars.beijing }

    private var todayWorkouts: [WorkoutRecord] {
        workouts.filter { calendar.isDate($0.date, inSameDayAs: Date()) }
    }

    private var todayMeals: [MealRecord] {
        meals.filter { calendar.isDate($0.date, inSameDayAs: Date()) }
    }

    private var latestWeight: BodyWeightRecord? {
        weightRecords.max { $0.date < $1.date }
    }

    private var weightDeltaText: String {
        guard weightRecords.count >= 2,
              let latest = latestWeight else { return "暂无变化" }
        let previous = weightRecords.sorted { $0.date < $1.date }.dropLast().last
        guard let previous else { return "暂无变化" }
        let delta = latest.weight - previous.weight
        if abs(delta) < 0.05 { return "持平" }
        return String(format: "%+.1f kg", delta)
    }

    private var weightChartDomain: ClosedRange<Double> {
        let values = weightRecords.map(\.weight)
        guard let minWeight = values.min(), let maxWeight = values.max() else {
            return 40...100
        }
        let padding = max(0.8, (maxWeight - minWeight) * 0.35)
        return (minWeight - padding)...(maxWeight + padding)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    fitnessHeader
                    weightChartCard
                    quickActions
                    todayWorkoutCard
                    todayMealsCard
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
            .background(AppColors.groupedBackground)
            .navigationTitle("健身")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        isShowingCalendar = true
                    } label: {
                        Label("日历", systemImage: "calendar")
                    }
                }
            }
            .sheet(isPresented: $isAddingWorkout) {
                AddWorkoutView { record in
                    modelContext.insert(record)
                }
            }
            .sheet(isPresented: $isAddingWeight) {
                AddWeightView(defaultWeight: latestWeight?.weight ?? 70) { record in
                    modelContext.insert(record)
                }
            }
            .sheet(isPresented: $isAddingMeal) {
                AddMealView { record in
                    modelContext.insert(record)
                }
            }
            .sheet(isPresented: $isShowingCalendar) {
                FitnessCalendarView(workouts: workouts, weights: weightRecords, meals: meals)
            }
        }
    }

    private var fitnessHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Date(), format: .dateTime.month().day().weekday(.wide))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text("今天训练 \(todayWorkouts.count) 次")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .lineLimit(2)
                }
                Spacer()
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(.teal, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            HStack(spacing: 10) {
                StatPill(
                    title: "当前体重",
                    value: latestWeight.map { String(format: "%.1f", $0.weight) } ?? "--",
                    color: .teal
                )
                StatPill(title: "变化", value: weightDeltaText, color: .orange)
                StatPill(title: "饮食", value: "\(todayMeals.count)/3", color: .green)
            }
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var weightChartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("体重变化")
                    .font(.headline)
                Spacer()
                Text("最近记录")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            if weightRecords.isEmpty {
                ContentUnavailableView(
                    "暂无体重记录",
                    systemImage: "chart.line.uptrend.xyaxis",
                    description: Text("添加体重后会在这里形成趋势线。")
                )
                    .frame(height: 190)
            } else {
                Chart(weightRecords.suffix(14)) { record in
                    LineMark(
                        x: .value("日期", record.date),
                        y: .value("体重", record.weight)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(.teal)

                    PointMark(
                        x: .value("日期", record.date),
                        y: .value("体重", record.weight)
                    )
                    .foregroundStyle(.teal)
                }
                .frame(height: 190)
                .chartYScale(domain: weightChartDomain)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4))
                }
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            FitnessActionButton(title: "运动", icon: "plus.circle.fill", color: .teal) { isAddingWorkout = true }
            FitnessActionButton(title: "体重", icon: "scalemass.fill", color: .orange) { isAddingWeight = true }
            FitnessActionButton(title: "饮食", icon: "camera.fill", color: .green) { isAddingMeal = true }
        }
    }

    private var todayWorkoutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("今日运动")
                    .font(.headline)
                Spacer()
                Button {
                    isAddingWorkout = true
                } label: {
                    Image(systemName: "plus")
                }
            }

            if todayWorkouts.isEmpty {
                Text("还没有记录运动")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                ForEach(todayWorkouts) { workout in
                    FitnessWorkoutRow(workout: workout)
                }
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var todayMealsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("今日饮食")
                    .font(.headline)
                Spacer()
                Button {
                    isAddingMeal = true
                } label: {
                    Image(systemName: "plus")
                }
            }

            if todayMeals.isEmpty {
                Text("还没有饮食图片记录")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(todayMeals) { meal in
                        FitnessMealTile(meal: meal)
                    }
                }
            }
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

#Preview("健身") {
    FitnessHomeView()
        .modelContainer(PreviewData.container)
}


struct FitnessActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3.weight(.bold))
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct FitnessWorkoutRow: View {
    let workout: WorkoutRecord

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: workout.category.symbolName)
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(workout.category == .cardio ? .teal : .orange, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(workout.title)
                    .font(.body.weight(.semibold))
                Text(workout.detailText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(workout.date, format: .dateTime.hour().minute())
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(AppColors.groupedBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct FitnessMealTile: View {
    let meal: MealRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let imageData = meal.imageData {
                TaskImageThumbnail(imageData: imageData, height: 110)
            } else {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(.green.opacity(0.12))
                    .frame(height: 110)
                    .overlay {
                        Image(systemName: "fork.knife")
                            .foregroundStyle(.green)
                    }
            }

            Text(meal.mealType.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(meal.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
        }
        .padding(10)
        .background(AppColors.groupedBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}


struct AddWorkoutView: View {
    @Environment(\.dismiss) private var dismiss

    let onSave: (WorkoutRecord) -> Void

    @State private var title = WorkoutTemplate.running.title
    @State private var category: WorkoutCategory = .cardio
    @State private var selectedTemplate: WorkoutTemplate = .running
    @State private var date = Date()
    @State private var durationMinutes = 45
    @State private var distanceKilometers = 5.0
    @State private var intensity: WorkoutIntensity = .medium
    @State private var averageHeartRate = 130
    @State private var setCount = 4
    @State private var repsPerSet = 10
    @State private var trainingWeight = 20.0
    @State private var bodyPart = "胸部"
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("运动") {
                    Picker("类型", selection: $category) {
                        ForEach(WorkoutCategory.allCases) { category in
                            Label(category.title, systemImage: category.symbolName).tag(category)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: category) { _, newCategory in
                        let first = WorkoutTemplate.options(for: newCategory).first ?? .running
                        selectedTemplate = first
                        title = first.title
                        if newCategory == .strength && bodyPart.isEmpty {
                            bodyPart = "胸部"
                        }
                    }

                    Picker("运动方式", selection: $selectedTemplate) {
                        ForEach(WorkoutTemplate.options(for: category)) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .onChange(of: selectedTemplate) { _, newTemplate in
                        title = newTemplate.title
                    }

                    TextField("自定义名称", text: $title)
                    DatePicker("时间", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }

                Section("基础数据") {
                    Stepper("时长 \(durationMinutes) 分钟", value: $durationMinutes, in: 5...360, step: 5)
                    Picker("强度", selection: $intensity) {
                        ForEach(WorkoutIntensity.allCases) { intensity in
                            Text(intensity.title).tag(intensity)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if category == .cardio {
                    Section("有氧参数") {
                        Stepper(value: $distanceKilometers, in: 0...100, step: 0.5) {
                            Text(String(format: "距离 %.1f km", distanceKilometers))
                        }
                        Stepper("平均心率 \(averageHeartRate)", value: $averageHeartRate, in: 60...220, step: 1)
                    }
                } else {
                    Section("无氧参数") {
                        Picker("训练部位", selection: $bodyPart) {
                            ForEach(["胸部", "背部", "腿部", "肩部", "手臂", "核心", "全身"], id: \.self) { part in
                                Text(part).tag(part)
                            }
                        }
                        Stepper("组数 \(setCount)", value: $setCount, in: 1...20, step: 1)
                        Stepper("每组 \(repsPerSet) 次", value: $repsPerSet, in: 1...50, step: 1)
                        Stepper(value: $trainingWeight, in: 0...300, step: 2.5) {
                            Text(String(format: "重量 %.1f kg", trainingWeight))
                        }
                    }
                }

                Section("备注") {
                    TextField("例如：状态、动作完成度、疼痛或疲劳感", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("记录运动")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        onSave(WorkoutRecord(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            date: date,
            durationMinutes: durationMinutes,
            distanceKilometers: category == .cardio ? distanceKilometers : 0,
            intensity: intensity,
            averageHeartRate: category == .cardio ? averageHeartRate : 0,
            setCount: category == .strength ? setCount : 0,
            repsPerSet: category == .strength ? repsPerSet : 0,
            trainingWeight: category == .strength ? trainingWeight : 0,
            bodyPart: category == .strength ? bodyPart : "",
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        ))
        dismiss()
    }
}


struct AddWeightView: View {
    @Environment(\.dismiss) private var dismiss

    let defaultWeight: Double
    let onSave: (BodyWeightRecord) -> Void

    @State private var date = Date()
    @State private var weight: Double
    @State private var notes = ""

    init(defaultWeight: Double, onSave: @escaping (BodyWeightRecord) -> Void) {
        self.defaultWeight = defaultWeight
        self.onSave = onSave
        _weight = State(initialValue: defaultWeight)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("体重") {
                    DatePicker("日期", selection: $date, displayedComponents: [.date, .hourAndMinute])
                    Stepper(value: $weight, in: 30...200, step: 0.1) {
                        Text(String(format: "%.1f kg", weight))
                    }
                    TextField("备注", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("记录体重")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { save() } }
            }
        }
    }

    private func save() {
        onSave(BodyWeightRecord(date: date, weight: weight, notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)))
        dismiss()
    }
}


struct AddMealView: View {
    @Environment(\.dismiss) private var dismiss

    let onSave: (MealRecord) -> Void

    @State private var mealType: MealType = .breakfast
    @State private var date = Date()
    @State private var title = ""
    @State private var notes = ""
    @State private var imageData: Data?
    @State private var selectedPhoto: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Form {
                Section("饮食") {
                    Picker("餐次", selection: $mealType) {
                        ForEach(MealType.allCases) { mealType in
                            Text(mealType.title).tag(mealType)
                        }
                    }
                    .pickerStyle(.segmented)
                    DatePicker("时间", selection: $date, displayedComponents: [.date, .hourAndMinute])
                    TextField("例如：鸡胸沙拉", text: $title)
                    TextField("备注", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                TaskImagePickerSection(imageData: $imageData, selectedPhoto: $selectedPhoto)
            }
            .navigationTitle("记录饮食")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && imageData == nil)
                }
            }
        }
    }

    private func save() {
        onSave(MealRecord(
            mealType: mealType,
            date: date,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? mealType.title : title.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            imageData: imageData
        ))
        dismiss()
    }
}


struct FitnessCalendarView: View {
    @Environment(\.dismiss) private var dismiss

    let workouts: [WorkoutRecord]
    let weights: [BodyWeightRecord]
    let meals: [MealRecord]

    @State private var displayedMonth = Date()
    @State private var selectedDate = Date()

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)
    private var calendar: Calendar { AppCalendars.beijing }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    monthControls
                    weekdayHeader
                    monthGrid
                    selectedDaySummary
                }
                .padding(18)
            }
            .background(AppColors.groupedBackground)
            .navigationTitle("健身日历")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } }
            }
        }
    }

    private var monthControls: some View {
        HStack {
            Button { moveMonth(-1) } label: { Image(systemName: "chevron.left") }
                .buttonStyle(.bordered)
            Spacer()
            Text(displayedMonth, format: .dateTime.year().month(.wide))
                .font(.title3.weight(.bold))
            Spacer()
            Button { moveMonth(1) } label: { Image(systemName: "chevron.right") }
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
                    FitnessDayCell(
                        date: date,
                        isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                        isToday: calendar.isDate(date, inSameDayAs: Date()),
                        workoutCount: workouts(on: date).count,
                        mealCount: meals(on: date).count,
                        hasWeight: weight(on: date) != nil
                    ) {
                        selectedDate = date
                    }
                } else {
                    Color.clear.frame(height: 64)
                }
            }
        }
    }

    private var selectedDaySummary: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(selectedDate, format: .dateTime.month().day().weekday(.wide))
                .font(.headline)

            if let weight = weight(on: selectedDate) {
                HStack {
                    Label(String(format: "%.1f kg", weight.weight), systemImage: "scalemass.fill")
                    Spacer()
                    Text(weight.date, format: .dateTime.hour().minute())
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline.weight(.semibold))
                .padding(12)
                .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            ForEach(workouts(on: selectedDate)) { workout in
                FitnessWorkoutRow(workout: workout)
            }

            let dayMeals = meals(on: selectedDate)
            if !dayMeals.isEmpty {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(dayMeals) { meal in
                        FitnessMealTile(meal: meal)
                    }
                }
            }

            if weight(on: selectedDate) == nil && workouts(on: selectedDate).isEmpty && dayMeals.isEmpty {
                Text("这天还没有健身或饮食记录")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }

    private var monthDays: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: displayedMonth),
              let dayRange = calendar.range(of: .day, in: .month, for: displayedMonth) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: interval.start)
        let leadingSpaces = (firstWeekday - calendar.firstWeekday + 7) % 7
        let dates = dayRange.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: interval.start)
        }
        return Array(repeating: nil, count: leadingSpaces) + dates
    }

    private func workouts(on date: Date) -> [WorkoutRecord] {
        workouts.filter { calendar.isDate($0.date, inSameDayAs: date) }.sorted { $0.date < $1.date }
    }

    private func meals(on date: Date) -> [MealRecord] {
        meals.filter { calendar.isDate($0.date, inSameDayAs: date) }.sorted { $0.date < $1.date }
    }

    private func weight(on date: Date) -> BodyWeightRecord? {
        weights.filter { calendar.isDate($0.date, inSameDayAs: date) }.max { $0.date < $1.date }
    }

    private func moveMonth(_ value: Int) {
        displayedMonth = calendar.date(byAdding: .month, value: value, to: displayedMonth) ?? displayedMonth
    }
}

struct FitnessDayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let workoutCount: Int
    let mealCount: Int
    let hasWeight: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Text(date, format: .dateTime.day())
                    .font(.headline.weight(.bold))
                HStack(spacing: 3) {
                    if workoutCount > 0 { Image(systemName: "figure.run") }
                    if mealCount > 0 { Image(systemName: "fork.knife") }
                    if hasWeight { Image(systemName: "scalemass") }
                }
                .font(.caption2)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .foregroundStyle(isSelected ? .white : .primary)
            .background(background)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var background: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.teal)
        } else if isToday {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.teal.opacity(0.12))
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(.background)
        }
    }
}
