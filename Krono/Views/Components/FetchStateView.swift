//
//  FetchStateView.swift
//  Krono
//

import SwiftUI

struct FetchStateView<T: RedactedPlaceholderProviding, Content: View, EmptyContent: View>: View {
    let state: FetchState<T>
    let isEmpty: (T) -> Bool
    let retryAction: (() -> Void)?
    @ViewBuilder let emptyContent: () -> EmptyContent
    @ViewBuilder let content: (T) -> Content

    init(
        state: FetchState<T>,
        isEmpty: @escaping (T) -> Bool,
        retryAction: (() -> Void)? = nil,
        @ViewBuilder emptyContent: @escaping () -> EmptyContent = { EmptyView() },
        @ViewBuilder content: @escaping (T) -> Content
    ) {
        self.state = state
        self.isEmpty = isEmpty
        self.retryAction = retryAction
        self.emptyContent = emptyContent
        self.content = content
    }

    var body: some View {
        switch state {
        case .loading:
            content(T.placeholder)
                .redacted(reason: .placeholder)
                .disabled(true)
                .allowsHitTesting(false)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Loading")
        case let .loaded(data):
            if isEmpty(data) {
                emptyContent()
            } else {
                content(data)
            }
        case let .error(error, previousData):
            if let previousData, !isEmpty(previousData) {
                content(previousData)
            } else {
                DefaultErrorStateView(error: error, retryAction: retryAction)
            }
        }
    }
}

extension FetchStateView where T: EmptyCheckable {
    init(
        state: FetchState<T>,
        retryAction: (() -> Void)? = nil,
        @ViewBuilder emptyContent: @escaping () -> EmptyContent = { EmptyView() },
        @ViewBuilder content: @escaping (T) -> Content
    ) {
        self.init(
            state: state,
            isEmpty: \.isEmpty,
            retryAction: retryAction,
            emptyContent: emptyContent,
            content: content
        )
    }
}

struct KronoStatusStateView: View {
    let systemImage: String
    let tint: Color
    let title: String
    let description: String
    var primaryActionTitle: String?
    var primaryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: KronoTheme.Spacing.xl) {
            Spacer()

            VStack(spacing: KronoTheme.Spacing.lg) {
                IconTile(systemImage: systemImage, tint: tint, size: .regular)

                VStack(spacing: KronoTheme.Spacing.sm) {
                    Text(title)
                        .kronoTextStyle(.heading2)
                        .foregroundStyle(Color.labelPrimary)
                        .multilineTextAlignment(.center)

                    Text(description)
                        .kronoTextStyle(.body)
                        .foregroundStyle(Color.labelSecondary)
                        .multilineTextAlignment(.center)
                }
            }

            if let primaryActionTitle, let primaryAction {
                Button(primaryActionTitle, action: primaryAction)
                    .buttonStyle(.kronoPrimary)
            }

            Spacer()
        }
        .padding(.horizontal, KronoTheme.Spacing.xl)
        .padding(.vertical, KronoTheme.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.canvasBackground)
    }
}

struct DefaultErrorStateView: View {
    let error: ErrorStateContent
    let retryAction: (() -> Void)?

    var body: some View {
        KronoStatusStateView(
            systemImage: error.symbolName,
            tint: .warningAlert,
            title: error.title,
            description: error.description,
            primaryActionTitle: retryAction == nil ? nil : "Try Again",
            primaryAction: retryAction
        )
    }
}

struct DefaultEmptyStateView: View {
    let systemImage: String
    let title: String
    let description: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        KronoStatusStateView(
            systemImage: systemImage,
            tint: .brandPrimary,
            title: title,
            description: description,
            primaryActionTitle: actionTitle,
            primaryAction: action
        )
    }
}

#if DEBUG
    private struct PreviewValue: RedactedPlaceholderProviding, EmptyCheckable {
        static let placeholder = PreviewValue(text: "Placeholder Content")

        let text: String

        var isEmpty: Bool {
            text.isEmpty
        }
    }

    #Preview("Loading") {
        FetchStateView(state: FetchState<PreviewValue>.loading) { value in
            Text(value.text)
                .insetGroupedCard()
        }
    }

    #Preview("Empty") {
        FetchStateView(
            state: FetchState<PreviewValue>.loaded(PreviewValue(text: "")),
            emptyContent: {
                DefaultEmptyStateView(
                    systemImage: "tray",
                    title: "No Expenses Yet",
                    description: "Log an expense to see it here."
                )
            }
        ) { value in
            Text(value.text)
        }
    }

    #Preview("Error") {
        FetchStateView(
            state: FetchState<PreviewValue>.error(
                ErrorStateContent(title: "Something Went Wrong", description: "Please try again."),
                nil
            ),
            retryAction: { }
        ) { value in
            Text(value.text)
        }
    }
#endif
