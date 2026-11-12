//
//  ContentView.swift
//  Krono
//
//  Created by Terrence Pramono on 10/28/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        LedgerView(
            periodTitle: LedgerMockData.periodTitle,
            summary: LedgerMockData.summary,
            sections: LedgerMockData.sections,
            marketRateText: LedgerMockData.marketRateText
        )
    }
}

#Preview {
    ContentView()
}
