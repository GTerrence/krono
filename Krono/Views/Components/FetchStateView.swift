//
//  FetchStateView.swift
//  Krono
//

import SwiftUI

struct FetchStateView<T: RedactedPlaceholderProviding, Content: View, EmptyContent: View, ErrorContent: View>: View {
    let state: FetchState<T>
    let isEmpty: (T) -> Bool
    @ViewBuilder let emptyContent: () -> EmptyContent
    @ViewBuilder let errorContent: (ErrorStateContent) -> ErrorContent
    @ViewBuilder let content: (T) -> Content

    init(
        state: FetchState<T>,
        isEmpty: @escaping (T) -> Bool,
        @ViewBuilder emptyContent: @escaping () -> EmptyContent = { EmptyView() },
        @ViewBuilder errorContent: @escaping (ErrorStateContent) -> ErrorContent,
        @ViewBuilder content: @escaping (T) -> Content
    ) {
        self.state = state
        self.isEmpty = isEmpty
        self.emptyContent = emptyContent
        self.errorContent = errorContent
        self.content = content
    }

    var body: some View {
        switch state {
        case .idle:
            EmptyView()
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
                errorContent(error)
            }
        }
    }
}

extension FetchStateView where T: EmptyCheckable {
    init(
        state: FetchState<T>,
        @ViewBuilder emptyContent: @escaping () -> EmptyContent = { EmptyView() },
        @ViewBuilder errorContent: @escaping (ErrorStateContent) -> ErrorContent,
        @ViewBuilder content: @escaping (T) -> Content
    ) {
        self.init(
            state: state,
            isEmpty: \.isEmpty,
            emptyContent: emptyContent,
            errorContent: errorContent,
            content: content
        )
    }
}

extension FetchStateView where ErrorContent == DefaultErrorStateView {
    init(
        state: FetchState<T>,
        isEmpty: @escaping (T) -> Bool,
        retryAction: (() -> Void)? = nil,
        @ViewBuilder emptyContent: @escaping () -> EmptyContent = { EmptyView() },
        @ViewBuilder content: @escaping (T) -> Content
    ) {
        self.init(
            state: state,
            isEmpty: isEmpty,
            emptyContent: emptyContent,
            errorContent: { error in
                DefaultErrorStateView(error: error, retryAction: retryAction)
            },
            content: content
        )
    }
}

extension FetchStateView where T: EmptyCheckable, ErrorContent == DefaultErrorStateView {
    init(
        state: FetchState<T>,
        retryAction: (() -> Void)? = nil,
        @ViewBuilder emptyContent: @escaping () -> EmptyContent = { EmptyView() },
        @ViewBuilder content: @escaping (T) -> Content
    ) {
        self.init(
            state: state,
            isEmpty: \.isEmpty,
            emptyContent: emptyContent,
            errorContent: { error in
                DefaultErrorStateView(error: error, retryAction: retryAction)
            },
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
    var secondaryActionTitle: String?
    var secondaryAction: (() -> Void)?

    private var hasActions: Bool {
        (primaryActionTitle != nil && primaryAction != nil)
            || (secondaryActionTitle != nil && secondaryAction != nil)
    }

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

            if hasActions {
                VStack(spacing: KronoTheme.Spacing.sm) {
                    if let primaryActionTitle, let primaryAction {
                        Button(primaryActionTitle, action: primaryAction)
                            .buttonStyle(.kronoPrimary)
                    }

                    if let secondaryActionTitle, let secondaryAction {
                        Button(secondaryActionTitle, action: secondaryAction)
                            .buttonStyle(.kronoSecondary)
                    }
                }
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
