//
//  todoListApp.swift
//  todoList
//
//  Created by tuosenhuang on 2026/6/30.
//

import SwiftUI
import SwiftData

@main
struct todoListApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
            WorkoutRecord.self,
            BodyWeightRecord.self,
            MealRecord.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
