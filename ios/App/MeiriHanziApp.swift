import SwiftUI
import WidgetKit

@main
struct MeiriHanziApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
                .tint(.vermilion)
        }
    }
}

extension Color {
    static let vermilion = Color(red: 222.0 / 255, green: 41.0 / 255, blue: 16.0 / 255)
}

struct HomeView: View {
    @Environment(\.scenePhase) private var phase
    @State private var days = Schedule.shared.recent(at: .now)
    @State private var showingHistory = false
    @State private var historyPath: [Date] = []
    @State private var showingCredits = false

    var body: some View {
        TabView(selection: $showingHistory) {
            NavigationStack {
                if let today = days.first {
                    LessonView(day: today)
                        .id(today.date)
                        .navigationTitle("Meiri Hanzi")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            Button("Data credits", systemImage: "info.circle") { showingCredits = true }
                        }
                }
            }
            .tabItem { Label("Today", systemImage: "sun.max") }
            .tag(false)
            NavigationStack(path: $historyPath) {
                List(days) { day in
                    NavigationLink(value: day.date) {
                        HStack(spacing: 16) {
                            Text(day.lesson.character).font(.largeTitle)
                            VStack(alignment: .leading) {
                                Text(day.lesson.pinyin).font(.headline)
                                Text(day.lesson.gloss).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(day.date, format: .dateTime.month().day())
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .navigationTitle("Last 30 days")
                .navigationDestination(for: Date.self) { date in
                    if let day = days.first(where: { $0.date == date }) {
                        LessonView(day: day)
                            .navigationBarTitleDisplayMode(.inline)
                    }
                }
            }
            .tabItem { Label("History", systemImage: "calendar") }
            .tag(true)
        }
        .sheet(isPresented: $showingCredits) { CreditsView() }
        .onChange(of: phase) { _, value in
            if value == .active { refresh() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            refresh()
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onOpenURL { url in
            guard url == DailyLesson.homeURL else { return }
            showingCredits = false
            historyPath = []
            showingHistory = false
            refresh()
        }
    }

    private func refresh() {
        days = Schedule.shared.recent(at: .now)
        if let selected = historyPath.last, !days.contains(where: { $0.date == selected }) {
            historyPath = []
        }
    }
}

struct CreditsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Link("Make Me a Hanzi", destination: URL(string: "https://github.com/skishore/makemeahanzi")!)
                    Text(StrokeBook.shared?.notice ?? "Stroke data unavailable.")
                    if let url = Bundle.main.url(forResource: "ARPHICPL", withExtension: "TXT"),
                       let license = try? String(contentsOf: url, encoding: .utf8)
                    {
                        if let data = Bundle.main.url(forResource: "strokes", withExtension: "json") {
                            ShareLink(items: [data, url]) { Label("Share data and license", systemImage: "square.and.arrow.up") }
                        }
                        Text(license).font(.footnote).textSelection(.enabled)
                    }
                }
                .padding()
            }
            .navigationTitle("Data credits")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
