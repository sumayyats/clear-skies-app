import SwiftUI

// Settings > Report or block (Figma 16), and the list of people you blocked (Figma 16d).

struct ReportOrBlockView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var blockedCount = 0

    var body: some View {
        CardPage(title: "Report or block") {
            Text("Open the “…” menu on any letter or story to report it or block the person.")
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
            // No arrow: a report is always about one post, so it starts from that post's own menu.
            CardRow(picture: .icon("IconJustice"), title: Text("Report a post"),
                    detail: Text("Tell us what is wrong. We review it."), ending: .none)
            NavigationLink { BlockedPeopleView() } label: {
                CardRow(picture: .icon("IconAsh"), title: Text("Blocked people"), detail: Text(countLine))
            }
            .buttonStyle(PressableStyle())
            NavigationLink { ContactView() } label: {
                CardRow(picture: .line(.envelope), title: Text("Contact us"), detail: Text("Report a problem or say hello"))
            }
            .buttonStyle(PressableStyle())
        }
        .onAppear { blockedCount = env.blocks.all.count }       // also after coming back from the list
    }

    private var countLine: LocalizedStringKey {
        switch blockedCount {
        case 0: "Nobody"
        case 1: "1 person"
        default: "\(blockedCount) people"
        }
    }
}

/// Letters are anonymous, so everyone here is called "Blocked person". The city helps you remember who it was.
struct BlockedPeopleView: View {
    @Environment(AppEnvironment.self) private var env
    @State private var people: [BlockList.Person] = []

    var body: some View {
        CardPage(title: "Blocked people") {
            Text(people.isEmpty ? "You haven’t blocked anyone." : "Their posts are hidden on this phone.")
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
            ForEach(people) { person in
                Button { unblock(person) } label: {
                    CardRow(picture: .icon("IconAsh"), title: Text("Blocked person"),
                            detail: person.city.map { Text("Posted from \($0)") }, ending: .word("Unblock"))
                }
                .buttonStyle(PressableStyle())
            }
        }
        .onAppear { people = env.blocks.people }
    }

    private func unblock(_ person: BlockList.Person) {
        env.blocks.remove(person.id)
        withAnimation { people = env.blocks.people }
    }
}
