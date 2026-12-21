//
//  ConnectionDetailView.swift
//  Dots
//
//  Created by Chaeeun Shin on 2023/07/20.
//

import SwiftUI
import AppIntents

/// 인맥 한 명의 상세. 시스템 List를 써서 안전 영역과 접히는 부분을 시스템이 피해 준다.
struct ConnectionDetailView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @StateObject private var viewModel = ConnectionDetailViewModel()
    @ObservedObject var person: NetworkingPersonEntity

    var body: some View {
        List {
            Section {
                header
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
            }

            strengthSection
            growthAreaSection
            noteSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle(person.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    viewModel.isWritingNote = true
                } label: {
                    Label("기록 추가", systemImage: "square.and.pencil")
                }
                Button {
                    viewModel.isEditing = true
                } label: {
                    Label("편집", systemImage: "pencil")
                }
            }
        }
        .alert("보완할 점 추가", isPresented: $viewModel.isAddingGrowthArea) {
            TextField("예: 일정 공유", text: $viewModel.newGrowthArea)
            Button("추가") { viewModel.saveNewGrowthArea(for: person, in: dotsStore) }
            Button("취소", role: .cancel) { viewModel.newGrowthArea = "" }
        } message: {
            Text("30자 이하로 적어 주세요.")
        }
        .userActivity("dev.dots.viewConnection", isActive: person.peopleID != nil) { activity in
            // 지금 보고 있는 인맥을 Siri가 "이 사람"으로 알아듣게 한다.
            if #available(iOS 18.2, *), let entity = ConnectionAppEntity(person: person) {
                activity.appEntityIdentifier = EntityIdentifier(for: entity)
            }
        }
        .sheet(isPresented: $viewModel.isEditing) {
            NavigationStack { AddConnectionView(mode: .edit(person)) }
        }
        .sheet(isPresented: $viewModel.isWritingNote) {
            NoteEditorView(target: .newNote(owner: person),
                           placeholder: "상대에 대해 남기고 싶은 점을 자유롭게 기록해 주세요.")
        }
        .sheet(item: $viewModel.noteBeingEdited) { note in
            NoteEditorView(target: .existing(note: note,
                                             id: note.networkingNoteID ?? UUID(),
                                             content: note.content ?? "",
                                             date: note.date ?? Date()),
                           placeholder: "상대에 대해 남기고 싶은 점을 자유롭게 기록해 주세요.")
        }
        .sheet(isPresented: $viewModel.isPickingStrengths, onDismiss: {
            viewModel.savePickedStrengths(for: person, in: dotsStore)
        }) {
            StrengthPickerSheet(selectedStrength: $viewModel.pickedStrengths)
        }
    }

    // MARK: - 머리 부분

    private var header: some View {
        VStack(spacing: 12) {
            ProfileAvatar(imageIndex: Int(person.profileImageIndex), size: 88)

            let subtitle = viewModel.subtitle(of: person)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.theme.text)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 12) {
                ContactActionButton(title: LocalizedStringResource("contact.action.message", defaultValue: "메시지", comment: "Short label under the round button that starts a text message."), systemImage: "message.fill", url: viewModel.messageURL(for: person))
                ContactActionButton(title: LocalizedStringResource("contact.action.call", defaultValue: "전화", comment: "Short label under the round button that starts a phone call."), systemImage: "phone.fill", url: viewModel.callURL(for: person))
                ContactActionButton(title: LocalizedStringResource("contact.action.mail", defaultValue: "메일", comment: "Short label under the round button that writes an email."), systemImage: "envelope.fill", url: viewModel.mailURL(for: person))
                ContactActionButton(title: LocalizedStringResource("contact.action.link", defaultValue: "링크", comment: "Short label under the round button that opens the person's LinkedIn link."), systemImage: "link", url: viewModel.linkURL(for: person))
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 강점

    private var strengthSection: some View {
        let strengths = viewModel.strengths(of: person)
        let common = viewModel.commonStrengths(of: person, mine: dotsStore.myStrength)

        return Section {
            if strengths.isEmpty {
                Text("등록된 강점이 없어요.")
                    .foregroundStyle(Color.theme.gray)
            } else {
                WrappingHStack(alignment: .leading) {
                    ForEach(strengths, id: \.self) { strength in
                        let highlighted = viewModel.showsCommonOnly && common.contains(strength)
                        Text(strength)
                            .font(.callout)
                            .foregroundStyle(highlighted ? Color.theme.bgPrimary : Color.theme.text)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(highlighted ? Color.theme.primary : Color.theme.secondary))
                            .accessibilityLabel(highlighted ? Text("\(strength), 공통 강점") : Text(strength))
                    }
                }
                .padding(.vertical, 4)
            }

            Toggle("나와 공통인 강점 표시", isOn: $viewModel.showsCommonOnly.animation())
                .tint(Color.theme.primary)

            Button {
                viewModel.beginPickingStrengths(for: person)
            } label: {
                Label("강점 편집", systemImage: "plus.circle")
            }
        } header: {
            Text("강점")
        } footer: {
            if viewModel.showsCommonOnly {
                Text(common.isEmpty ? "아직 겹치는 강점이 없어요." : "강조된 강점이 나와 같은 강점이에요.")
            }
        }
    }

    // MARK: - 보완할 점

    private var growthAreaSection: some View {
        let areas = viewModel.growthAreas(of: person)

        return Section {
            if areas.isEmpty {
                Text("등록된 보완할 점이 없어요.")
                    .foregroundStyle(Color.theme.gray)
            } else {
                ForEach(areas, id: \.self) { area in
                    Text(area)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                dotsStore.removeGrowthArea(area, from: person)
                            } label: {
                                Label("삭제", systemImage: "trash")
                            }
                        }
                }
            }

            if viewModel.canAddGrowthArea(to: person) {
                Button {
                    viewModel.beginAddingGrowthArea()
                } label: {
                    Label("보완할 점 추가", systemImage: "plus.circle")
                }
            }
        } header: {
            Text("보완할 점")
        } footer: {
            Text("상대를 평가하려는 게 아니라, 함께 일할 때 도움이 될 점을 적어 두는 곳이에요.")
        }
    }

    // MARK: - 기록

    private var noteSection: some View {
        let notes = viewModel.sortedNotes(of: person)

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
            Text("상대 기록")
        }
    }
}

/// 연락 버튼. 연결할 값이 없으면 꺼진다.
struct ContactActionButton: View {
    let title: LocalizedStringResource
    let systemImage: String
    let url: URL?

    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let url { openURL(url) }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(url == nil ? Color.theme.disabled : Color.theme.primary))
                    .foregroundStyle(Color.theme.bgPrimary)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(Color.theme.text)
            }
        }
        .buttonStyle(.plain)
        .disabled(url == nil)
        .frame(minWidth: 60)
    }
}
