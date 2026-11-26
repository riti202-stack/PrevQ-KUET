import SwiftUI

enum AppTab: Hashable {
    case browse, upload, bookmarks, profile
}

struct MainTabView: View {
    @State private var selectedTab: AppTab = .browse

    var body: some View {
        TabView(selection: $selectedTab) {
            QuestionListView()
                .tabItem { Label("Browse", systemImage: "doc.text.magnifyingglass") }
                .tag(AppTab.browse)

            NavigationStack {
                UploadQuestionView(onFinish: { selectedTab = .browse })
            }
            .tabItem { Label("Upload", systemImage: "square.and.arrow.up") }
            .tag(AppTab.upload)

            BookmarksView()
                .tabItem { Label("Bookmarks", systemImage: "bookmark") }
                .tag(AppTab.bookmarks)

            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                .tag(AppTab.profile)
        }
        .tint(.indigo)
    }
}
