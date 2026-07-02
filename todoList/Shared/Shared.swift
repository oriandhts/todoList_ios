import SwiftUI
import Foundation
import CoreTransferable
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

enum AppCalendars {
    static var beijing: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current
        return calendar
    }
}

enum AppColors {
    static var groupedBackground: Color {
#if os(iOS)
        Color(.systemGroupedBackground)
#elseif os(macOS)
        Color(nsColor: .windowBackgroundColor)
#else
        Color(.background)
#endif
    }
}

enum TodoViewMode: String, CaseIterable {
    case list
    case timeline
}

enum SummaryScope: String, CaseIterable {
    case month
    case year
}

struct TaskDraft {
    let title: String
    let notes: String
    let startDate: Date
    let endDate: Date
    let reminderDate: Date
    let hasEndDate: Bool
    let hasReminder: Bool
    let priority: Int
    let imageData: Data?
}


struct PickedImageData: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            PickedImageData(data: data)
        }
    }
}


struct DayCell: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let totalCount: Int
    let completedCount: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(date, format: .dateTime.day())
                    .font(.headline.weight(.bold))

                if totalCount > 0 {
                    Text("\(completedCount)/\(totalCount)")
                        .font(.caption2.weight(.semibold))
                        .monospacedDigit()
                } else {
                    Circle()
                        .fill(.clear)
                        .frame(width: 4, height: 4)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 58)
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

struct EmptyTodoView: View {
    let isSearching: Bool
    let addAction: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: isSearching ? "magnifyingglass" : "checkmark.seal")
                .font(.system(size: 42, weight: .semibold))
                .foregroundStyle(.teal)

            Text(isSearching ? "没有匹配的事项" : "这天还很清爽")
                .font(.headline)

            Text(isSearching ? "换个关键词再试试。" : "添加一个代办，安排今天接下来要做的事。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if !isSearching {
                Button(action: addAction) {
                    Label("添加代办", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct ProgressRing: View {
    let progress: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(.teal.opacity(0.16), lineWidth: 7)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(.teal, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(progress, format: .percent.precision(.fractionLength(0)))
                .font(.caption.weight(.bold))
                .monospacedDigit()
        }
    }
}

struct StatPill: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.weight(.bold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
