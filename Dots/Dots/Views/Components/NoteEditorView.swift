//
//  NoteEditorView.swift
//  Dots
//
//  강점 기록과 상대 기록을 새로 쓰거나 고치는 화면.
//

import SwiftUI

struct NoteEditorView: View {
    enum Target {
        case newNote(owner: NSObject)          // MyStrengthEntity 또는 NetworkingPersonEntity
        case existing(note: NSObject, id: UUID, content: String, date: Date)
    }

    @EnvironmentObject var dotsStore: DotsStore
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isEditorFocused: Bool

    let target: Target
    let placeholder: LocalizedStringKey

    @State private var text: String
    @State private var isConfirmingDiscard = false
    private let originalText: String
    private let date: Date

    init(target: Target, placeholder: LocalizedStringKey) {
        self.target = target
        self.placeholder = placeholder
        switch target {
        case .newNote:
            originalText = ""
            date = Date()
        case .existing(_, _, let content, let date):
            originalText = content
            self.date = date
        }
        _text = State(initialValue: originalText)
    }

    private var hasChanges: Bool { text != originalText }
    private var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .focused($isEditorFocused)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 12)

                if text.isEmpty {
                    Text(placeholder)
                        .foregroundStyle(Color.theme.gray)
                        .padding(.horizontal, 17)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                }
            }
            .navigationTitle(date.formatted(date: .long, time: .omitted))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        if hasChanges && !isEmpty { isConfirmingDiscard = true } else { dismiss() }
                    } label: {
                        Label("취소", systemImage: "xmark")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        save()
                    } label: {
                        Label("저장", systemImage: "checkmark")
                    }
                    .disabled(isEmpty || !hasChanges)
                }
            }
            .confirmationDialog("작성 중인 내용을 저장하지 않고 닫을까요?", isPresented: $isConfirmingDiscard, titleVisibility: .visible) {
                Button("저장하지 않고 닫기", role: .destructive) { dismiss() }
                Button("계속 쓰기", role: .cancel) { }
            }
            .onAppear { isEditorFocused = originalText.isEmpty }
        }
        .interactiveDismissDisabled(hasChanges && !isEmpty)
    }

    private func save() {
        switch target {
        case .newNote(let owner):
            dotsStore.addNote(date: date, content: text, entity: owner)
        case .existing(let note, let id, _, _):
            dotsStore.updateNote(id: id, date: date, content: text, entity: note)
        }
        dismiss()
    }
}
