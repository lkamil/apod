//
//  APODApp.swift
//  APOD
//
//  Created by Laila Kamil on 03.07.26.
//

import SwiftUI
import SwiftData

@main
struct APODApp: App {
    var body: some Scene {
        WindowGroup {
            ListView()
        }
        .modelContainer(for: AstroEntity.self)
    }
}
