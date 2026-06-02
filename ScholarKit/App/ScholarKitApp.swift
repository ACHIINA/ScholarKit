import SwiftUI
import SwiftData

@main
struct ScholarKitApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    Task { await NotificationService.requestPermission() }
                }
        }
        .modelContainer(for: [
            ArchiveItem.self,
            ResearchProject.self,
            ResearchTask.self,
            Memo.self,
            VoiceMemoItem.self,
            Book.self,
            TimelineEvent.self,
            HistoricalPerson.self,
            ChatMessage.self,
            ScanSession.self,
            ResearchQuestion.self,
            InterviewRecord.self,
            QuoteCard.self
        ])
    }
}
