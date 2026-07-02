//
//  Item.swift
//  todoList
//
//  Created by tuosenhuang on 2026/6/30.
//

import Foundation
import SwiftData

@Model
final class Item {
    var title: String
    var notes: String
    var startDate: Date
    var endDate: Date?
    var reminderDate: Date?
    var priority: Int
    var isCompleted: Bool
    var createdAt: Date
    var completedAt: Date?
    var imageData: Data?

    init(
        title: String,
        notes: String = "",
        startDate: Date = Date(),
        endDate: Date? = nil,
        reminderDate: Date? = nil,
        priority: Int = 1,
        isCompleted: Bool = false,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        imageData: Data? = nil
    ) {
        self.title = title
        self.notes = notes
        self.startDate = startDate
        self.endDate = endDate
        self.reminderDate = reminderDate
        self.priority = priority
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.imageData = imageData
    }
}
