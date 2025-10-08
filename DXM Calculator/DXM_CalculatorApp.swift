//
//  DXM_CalculatorApp.swift
//  DXM Calculator
//
//  Created by Jack Mangano on 3/22/25.
//

import SwiftUI
import SwiftData

@main
struct DXM_CalculatorApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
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
            ContentView(value: 0.0, name: "Default Name", type: "HBr")
        }
        .modelContainer(sharedModelContainer)
    }
}
