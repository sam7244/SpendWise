import SwiftUI

struct AssistantView: View {
    @StateObject private var viewModel: AssistantViewModel
    @FocusState private var isInputFocused: Bool

    init(viewModel: @autoclosure @escaping () -> AssistantViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.availability {
                case .available:
                    conversation
                case .unavailable(let reason):
                    EmptyStateView(
                        systemImage: "apple.intelligence",
                        title: "Assistant Unavailable",
                        message: reason
                    )
                }
            }
            .background(Color("ThemeBackground"))
            .navigationTitle("Ask SpendWise")
            .mainScreenChrome()
            .toolbar {
                if !viewModel.messages.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Clear", systemImage: "trash") { viewModel.clear() }
                            .disabled(viewModel.isResponding)
                    }
                }
            }
        }
    }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: CardMetrics.stackSpacing) {
                    if viewModel.messages.isEmpty {
                        intro
                    }
                    ForEach(viewModel.messages) { message in
                        MessageBubble(message: message, isResponding: viewModel.isResponding)
                            .id(message.id)
                    }
                }
                .padding(CardMetrics.screenPadding)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: viewModel.messages) { _, messages in
                guard let last = messages.last else { return }
                withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
            }
            .safeAreaInset(edge: .bottom) { inputBar }
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Ask about your spending", systemImage: "sparkles")
                .font(.headline)
            Text("Answers are worked out on this iPhone from your own transactions. Nothing is sent to a server.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ForEach(viewModel.suggestions, id: \.self) { suggestion in
                Button {
                    Task { await viewModel.send(suggestion) }
                } label: {
                    Text(suggestion)
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .cardStyle()
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("Ask a question", text: $viewModel.draft, axis: .vertical)
                .lineLimit(1...4)
                .focused($isInputFocused)
                .submitLabel(.send)
                .onSubmit { Task { await viewModel.send() } }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color("ThemeCard"), in: Capsule())
            Button {
                Task { await viewModel.send() }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title)
            }
            .disabled(viewModel.draft.trimmingCharacters(in: .whitespaces).isEmpty || viewModel.isResponding)
            .accessibilityLabel("Send question")
        }
        .padding(.horizontal, CardMetrics.screenPadding)
        .padding(.vertical, 8)
        .background(.bar)
    }
}

private struct MessageBubble: View {
    let message: AssistantMessage
    let isResponding: Bool

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 48) }
            Group {
                if message.text.isEmpty && isResponding {
                    ProgressView()
                        .accessibilityLabel("Working out the answer")
                } else {
                    Text(message.text)
                        .font(.body)
                        .textSelection(.enabled)
                }
            }
            .padding(12)
            .foregroundStyle(message.role == .user ? Color.white : Color(.label))
            .background(
                message.role == .user ? AnyShapeStyle(Color("HeroCard")) : AnyShapeStyle(Color("ThemeCard")),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            if message.role == .assistant { Spacer(minLength: 48) }
        }
    }
}
