//
//  ContentView.swift
//  Krono
//
//  Created by Terrence Pramono on 10/28/26.
//

import SwiftUI

struct ContentView: View {
    @State private var containerResult = Result { try DIContainer() }

    var body: some View {
        switch containerResult {
        case let .success(container):
            LedgerView(viewModel: container.makeLedgerViewModel())
        case let .failure(error):
            DefaultErrorStateView(
                error: ErrorStateContent(
                    title: "Unable to Open Storage",
                    description: error.localizedDescription
                ),
                retryAction: {
                    containerResult = Result { try DIContainer() }
                }
            )
        }
    }
}

#Preview {
    LedgerView(viewModel: DIContainer.preview().makeLedgerViewModel())
}
