//
//  ContentView.swift
//  Krono
//
//  Created by Terrence Pramono on 10/28/26.
//

import SwiftUI

struct ContentView: View {
    @State private var viewModelResult = Result { try DIContainer.shared.makeLedgerViewModel() }

    var body: some View {
        switch viewModelResult {
        case let .success(viewModel):
            LedgerView(viewModel: viewModel)
        case let .failure(error):
            DefaultErrorStateView(
                error: ErrorStateContent(
                    title: "Unable to Open Storage",
                    description: error.localizedDescription
                ),
                retryAction: {
                    viewModelResult = Result { try DIContainer.shared.makeLedgerViewModel() }
                }
            )
        }
    }
}

#if DEBUG
    #Preview {
        LedgerView(viewModel: DIContainer.previewLedgerViewModel())
    }
#endif
