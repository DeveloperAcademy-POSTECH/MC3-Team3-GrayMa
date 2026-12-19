//
//  MyStrengthDetailView.swift
//  Dots
//
//  강점 하나의 상세: 같은 강점을 가진 인맥과 기록.
//

import SwiftUI

struct MyStrengthDetailView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @StateObject private var viewModel = MyStrengthDetailViewModel()
    @ObservedObject var myStrengthEntity: MyStrengthEntity

    @State private var selectedLevel = 0

    private var level: StrengthLevel { StrengthLevel(level: myStrengthEntity.strengthLevel) }
    private var strengthName: String { myStrengthEntity.ownStrength?.strengthName ?? "" }

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    Image(level.rawValue)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 44, height: 44)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(strengthName)
                            .font(.title2.bold())
                            .foregroundStyle(Color.theme.gray5Dark)
                        Text(level.title)
                            .font(.subheadline)
                            .foregroundStyle(Color.theme.text)
                    }
                }
                .listRowBackground(Color.clear)
            }

            relatedPeopleSection
            noteSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle(strengthName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    viewModel.isWritingNote = true
                } label: {
                    Label("새 기록", systemImage: "square.and.pencil")
                }
                Button {
                    selectedLevel = Int(myStrengthEntity.strengthLevel)
                    viewModel.isChangingLevel = true
                } label: {
                    Label("레벨 변경", systemImage: "chart.bar")
                }
            }
        }
        .sheet(isPresented: $viewModel.isChangingLevel) {
            ChangeLevelView(selectedLevel: $selectedLevel, strengthName: strengthName)
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $viewModel.isWritingNote) {
            NoteEditorView(target: .newNote(owner: myStrengthEntity),
                           placeholder: "어떤 것을 배웠나요? 자유롭게 기록해 주세요.")
        }
        .sheet(item: $viewModel.noteBeingEdited) { note in
            NoteEditorView(target: .existing(note: note,
                                             id: note.myStrengthNoteID ?? UUID(),
                                             content: note.content ?? "",
                                             date: note.date ?? Date()),
                           placeholder: "어떤 것을 배웠나요? 자유롭게 기록해 주세요.")
        }
    }

    @ViewBuilder
    private var relatedPeopleSection: some View {
        let people = viewModel.relatedPeople(for: myStrengthEntity, in: dotsStore.networkingPeople)
        if !people.isEmpty {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(people, id: \.objectID) { person in
                            RelatedPersonView(entity: person)
                        }
                    }
                    .padding(.vertical, 4)
                }
            } header: {
                Text("같은 강점을 가진 인맥")
            }
        }
    }

    private var noteSection: some View {
        let notes = viewModel.sortedNotes(for: myStrengthEntity)

        return Section {
            if notes.isEmpty {
                Text("저장된 기록이 없어요.")
                    .foregroundStyle(Color.theme.gray)
            } else {
                ForEach(notes, id: \.objectID) { note in
                    Button {
                        viewModel.noteBeingEdited = note
                    } label: {
                        NoteRowView(content: note.content ?? "", date: note.date)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            dotsStore.deleteNote(entity: note)
                        } label: {
                            Label("삭제", systemImage: "trash")
                        }
                    }
                }
            }
        } header: {
            Text("기록")
        }
    }
}
