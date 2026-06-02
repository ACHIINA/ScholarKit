import SwiftUI
import SwiftData

struct PersonListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \HistoricalPerson.name) private var persons: [HistoricalPerson]
    private let project: ResearchProject?
    @State private var showAdd = false
    @State private var searchText = ""

    init(project: ResearchProject? = nil) {
        self.project = project
    }

    private var scopedPersons: [HistoricalPerson] {
        guard let project else { return persons }
        return persons.filter { $0.project?.id == project.id }
    }

    var filtered: [HistoricalPerson] {
        guard !searchText.isEmpty else { return scopedPersons }
        return scopedPersons.filter { $0.name.localizedCaseInsensitiveContains(searchText) ||
                                $0.role.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        List {
            ForEach(filtered) { person in
                NavigationLink(destination: PersonDetailView(person: person)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(person.name).font(.body)
                        HStack {
                            if !person.role.isEmpty {
                                Text(person.role).font(.caption).foregroundStyle(.secondary)
                            }
                            if let birth = person.birthYear {
                                let death = person.deathYear.map { "–\($0)" } ?? "–"
                                Text("(\(birth)\(death))").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .onDelete { offsets in offsets.forEach { context.delete(filtered[$0]) } }
        }
        .searchable(text: $searchText, prompt: "人名・役職で検索")
        .navigationTitle(project == nil ? "人物整理" : "\(project?.title ?? "")の人物")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) { PersonAddView(project: project) }
    }
}

struct PersonDetailView: View {
    @Bindable var person: HistoricalPerson
    @Query(sort: \ResearchProject.createdAt) private var projects: [ResearchProject]

    var body: some View {
        Form {
            Section("基本情報") {
                Picker("プロジェクト", selection: projectSelection) {
                    Text("未分類").tag(nil as UUID?)
                    ForEach(projects) { project in
                        Text(project.title).tag(project.id as UUID?)
                    }
                }
                TextField("氏名", text: $person.name)
                TextField("役職・肩書き", text: $person.role)
            }
            Section("生没年") {
                OptionalIntField(label: "生年", value: $person.birthYear)
                OptionalIntField(label: "没年", value: $person.deathYear)
            }
            Section("メモ") {
                TextEditor(text: $person.notes).frame(minHeight: 80)
            }
        }
        .navigationTitle(person.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var projectSelection: Binding<UUID?> {
        Binding {
            person.project?.id
        } set: { newValue in
            person.project = projects.first { $0.id == newValue }
        }
    }
}

struct PersonAddView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let project: ResearchProject?
    @State private var name = ""
    @State private var role = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("氏名", text: $name)
                TextField("役職・肩書き", text: $role)
            }
            .navigationTitle("人物を追加")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") {
                        let p = HistoricalPerson(name: name, role: role)
                        p.project = project
                        context.insert(p)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
    }
}

struct OptionalIntField: View {
    let label: String
    @Binding var value: Int?
    @State private var text: String = ""

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            TextField("年", text: $text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
                .onAppear { text = value.map(String.init) ?? "" }
                .onChange(of: text) { _, v in value = Int(v) }
        }
    }
}
