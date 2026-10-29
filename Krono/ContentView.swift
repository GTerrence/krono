//
//  ContentView.swift
//  Krono
//
//  Created by Terrence Pramono on 10/28/26.
//

import CoreCurrencyEngine
import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Hello, world!")
        }
        .padding()
        .task {
            let results = try? await FrankfurterAPIClient().fetchRates()
            print(results ?? [:])
        }
    }
}

#Preview {
    ContentView()
}
