import Foundation
import SwiftData

@Model
final class WorkoutRecord {
    var title: String
    var categoryRawValue: String
    var date: Date
    var durationMinutes: Int
    var calories: Int
    var distanceKilometers: Double
    var intensityRawValue: String
    var averageHeartRate: Int
    var setCount: Int
    var repsPerSet: Int
    var trainingWeight: Double
    var bodyPart: String
    var notes: String
    var createdAt: Date

    init(
        title: String,
        category: WorkoutCategory,
        date: Date = Date(),
        durationMinutes: Int = 30,
        calories: Int = 0,
        distanceKilometers: Double = 0,
        intensity: WorkoutIntensity = .medium,
        averageHeartRate: Int = 0,
        setCount: Int = 0,
        repsPerSet: Int = 0,
        trainingWeight: Double = 0,
        bodyPart: String = "",
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.title = title
        self.categoryRawValue = category.rawValue
        self.date = date
        self.durationMinutes = durationMinutes
        self.calories = calories
        self.distanceKilometers = distanceKilometers
        self.intensityRawValue = intensity.rawValue
        self.averageHeartRate = averageHeartRate
        self.setCount = setCount
        self.repsPerSet = repsPerSet
        self.trainingWeight = trainingWeight
        self.bodyPart = bodyPart
        self.notes = notes
        self.createdAt = createdAt
    }

    var category: WorkoutCategory {
        get { WorkoutCategory(rawValue: categoryRawValue) ?? .cardio }
        set { categoryRawValue = newValue.rawValue }
    }

    var intensity: WorkoutIntensity {
        get { WorkoutIntensity(rawValue: intensityRawValue) ?? .medium }
        set { intensityRawValue = newValue.rawValue }
    }

    var detailText: String {
        switch category {
        case .cardio:
            var parts = ["有氧训练", "\(durationMinutes) 分钟"]
            if distanceKilometers > 0 {
                parts.append(String(format: "%.1f km", distanceKilometers))
            }
            parts.append(intensity.title)
            if averageHeartRate > 0 {
                parts.append("心率 \(averageHeartRate)")
            }
            return parts.joined(separator: " · ")
        case .strength:
            var parts = ["无氧训练", "\(durationMinutes) 分钟"]
            if setCount > 0 && repsPerSet > 0 {
                parts.append("\(setCount) 组 x \(repsPerSet) 次")
            }
            if trainingWeight > 0 {
                parts.append(String(format: "%.1f kg", trainingWeight))
            }
            if !bodyPart.isEmpty {
                parts.append(bodyPart)
            }
            return parts.joined(separator: " · ")
        }
    }
}


@Model
final class BodyWeightRecord {
    var date: Date
    var weight: Double
    var notes: String
    var createdAt: Date

    init(date: Date = Date(), weight: Double, notes: String = "", createdAt: Date = Date()) {
        self.date = date
        self.weight = weight
        self.notes = notes
        self.createdAt = createdAt
    }
}


@Model
final class MealRecord {
    var mealTypeRawValue: String
    var date: Date
    var title: String
    var notes: String
    var imageData: Data?
    var createdAt: Date

    init(
        mealType: MealType,
        date: Date = Date(),
        title: String,
        notes: String = "",
        imageData: Data? = nil,
        createdAt: Date = Date()
    ) {
        self.mealTypeRawValue = mealType.rawValue
        self.date = date
        self.title = title
        self.notes = notes
        self.imageData = imageData
        self.createdAt = createdAt
    }

    var mealType: MealType {
        get { MealType(rawValue: mealTypeRawValue) ?? .breakfast }
        set { mealTypeRawValue = newValue.rawValue }
    }
}


enum WorkoutCategory: String, CaseIterable, Identifiable {
    case cardio
    case strength

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cardio: return "有氧训练"
        case .strength: return "无氧训练"
        }
    }

    var symbolName: String {
        switch self {
        case .cardio: return "figure.run"
        case .strength: return "dumbbell.fill"
        }
    }
}

enum WorkoutIntensity: String, CaseIterable, Identifiable {
    case low
    case medium
    case high

    var id: String { rawValue }

    var title: String {
        switch self {
        case .low: return "低强度"
        case .medium: return "中强度"
        case .high: return "高强度"
        }
    }
}

enum WorkoutTemplate: String, CaseIterable, Identifiable {
    case running
    case briskWalking
    case cycling
    case swimming
    case jumpRope
    case elliptical
    case hiit
    case chest
    case back
    case legs
    case shoulders
    case arms
    case core
    case fullBody

    var id: String { rawValue }

    var title: String {
        switch self {
        case .running: return "跑步"
        case .briskWalking: return "快走"
        case .cycling: return "骑行"
        case .swimming: return "游泳"
        case .jumpRope: return "跳绳"
        case .elliptical: return "椭圆机"
        case .hiit: return "HIIT"
        case .chest: return "胸部训练"
        case .back: return "背部训练"
        case .legs: return "腿部训练"
        case .shoulders: return "肩部训练"
        case .arms: return "手臂训练"
        case .core: return "核心训练"
        case .fullBody: return "全身力量"
        }
    }

    var category: WorkoutCategory {
        switch self {
        case .running, .briskWalking, .cycling, .swimming, .jumpRope, .elliptical, .hiit:
            return .cardio
        case .chest, .back, .legs, .shoulders, .arms, .core, .fullBody:
            return .strength
        }
    }

    static func options(for category: WorkoutCategory) -> [WorkoutTemplate] {
        allCases.filter { $0.category == category }
    }
}


enum MealType: String, CaseIterable, Identifiable {
    case breakfast
    case lunch
    case dinner

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: return "早餐"
        case .lunch: return "午餐"
        case .dinner: return "晚餐"
        }
    }
}
