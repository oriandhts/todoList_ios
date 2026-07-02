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

@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let schema = Schema([Item.self, WorkoutRecord.self, BodyWeightRecord.self, MealRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [configuration])
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        func date(hour: Int, minute: Int = 0) -> Date {
            calendar.date(byAdding: .minute, value: hour * 60 + minute, to: today) ?? today
        }

        func date(dayOffset: Int, hour: Int, minute: Int = 0) -> Date {
            let targetDay = calendar.date(byAdding: .day, value: dayOffset, to: today) ?? today
            return calendar.date(byAdding: .minute, value: hour * 60 + minute, to: targetDay) ?? targetDay
        }

        let samples = [
            Item(
                title: "补交体检预约",
                notes: "昨天没处理，今天需要补上",
                startDate: date(dayOffset: -1, hour: 16),
                endDate: date(dayOffset: -1, hour: 16, minute: 30),
                priority: 3
            ),
            Item(
                title: "跨日事项整理",
                notes: "把零散想法整理到今天列表",
                startDate: date(hour: 0, minute: 30),
                endDate: date(hour: 1, minute: 20),
                priority: 1
            ),
            Item(
                title: "清晨阅读",
                notes: "读完产品设计案例",
                startDate: date(hour: 2, minute: 10),
                endDate: date(hour: 3, minute: 10),
                priority: 2
            ),
            Item(
                title: "晨间整理计划",
                notes: "确认今天最重要的 3 件事",
                startDate: date(hour: 8, minute: 30),
                endDate: date(hour: 9, minute: 15),
                reminderDate: date(hour: 8, minute: 20),
                priority: 2
            ),
            Item(
                title: "产品方案评审",
                notes: "整理 todoList 首页交互和时间段视图",
                startDate: date(hour: 10),
                endDate: date(hour: 11, minute: 30),
                reminderDate: date(hour: 9, minute: 50),
                priority: 3
            ),
            Item(
                title: "午后健身",
                notes: "力量训练 45 分钟",
                startDate: date(hour: 14),
                endDate: date(hour: 14, minute: 45),
                priority: 1
            ),
            Item(
                title: "复盘今天完成事项",
                notes: "记录完成情况和明天安排",
                startDate: date(hour: 20, minute: 30),
                endDate: date(hour: 21),
                priority: 2,
                isCompleted: true,
                completedAt: date(hour: 21)
            )
        ]

        samples.forEach { container.mainContext.insert($0) }

        for index in 0..<7 {
            let day = calendar.date(byAdding: .day, value: index - 6, to: today) ?? today
            container.mainContext.insert(BodyWeightRecord(date: day, weight: 72.4 - Double(index) * 0.18))
        }

        container.mainContext.insert(WorkoutRecord(
            title: "户外慢跑",
            category: .cardio,
            date: date(hour: 7, minute: 30),
            durationMinutes: 35,
            distanceKilometers: 5.2,
            intensity: .medium,
            averageHeartRate: 138,
            notes: "配速稳定"
        ))
        container.mainContext.insert(WorkoutRecord(
            title: "上肢力量训练",
            category: .strength,
            date: date(hour: 18, minute: 20),
            durationMinutes: 50,
            intensity: .high,
            setCount: 5,
            repsPerSet: 8,
            trainingWeight: 60,
            bodyPart: "上肢",
            notes: "卧推和划船"
        ))
        container.mainContext.insert(MealRecord(
            mealType: .breakfast,
            date: date(hour: 8, minute: 20),
            title: "燕麦酸奶和鸡蛋",
            notes: "高蛋白早餐"
        ))
        container.mainContext.insert(MealRecord(
            mealType: .lunch,
            date: date(hour: 12, minute: 40),
            title: "鸡胸肉沙拉",
            notes: "少油"
        ))

        return container
    }()
}
