//
//  KronoApp.swift
//  Krono
//
//  Created by Terrence Pramono on 10/28/26.
//

import SwiftUI

@main
struct KronoApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(DeepLinkHandler.shared)
                .onOpenURL { url in
                    DeepLinkHandler.shared.handle(url)
                }
        }
    }
}
