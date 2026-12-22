import SwiftUI

// Opens when you tap a pin: the photo with the city, haze level and date printed over it,
// the flag as a stamp, the note, tags, AQI, and a "…" menu with Report and Block.

struct SkyDetailSheet: View {
    let sky: Sky
    var onBlocked: () -> Void = {}

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @State private var showReport = false
    @State private var showBlock = false
    @State private var thanks: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.m) {
                header
                SkyPhoto(sky: sky, url: env.skies.photoURL(for: sky))
                    .overlay(alignment: .topTrailing) { FlagStamp(code: sky.countryCode).padding(10) }

                if let note = sky.note, !note.isEmpty, !sky.isSample {
                    Text(note)
                        .font(.csBody)
                        .foregroundStyle(Color.csInk)
                }

                if !sky.tags.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(sky.tags, id: \.self) { raw in
                            Text(SkyTag(rawValue: raw)?.title ?? raw)
                                .font(.system(.footnote, design: .rounded, weight: .bold))
                                .foregroundStyle(Color.csInk)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 32)
                                .background(Color.csSurface, in: Capsule())
                        }
                    }
                }

                if let aqi = sky.aqi {
                    AirQualityChip(level: SkyText.airQualityLevel(for: aqi),
                                   text: "AQI \(aqi) · \(SkyText.airQualityLevel(for: aqi).rawValue)")
                }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.top, CSSpace.huge)     // breathing room under the sheet's grab handle
            .padding(.bottom, CSSpace.m)
        }
        .background(Color.csBackground)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .confirmationDialog("Why are you reporting this?", isPresented: $showReport, titleVisibility: .visible) {
            ForEach(ReportReason.allCases) { reason in
                Button(reason.title) { Task { await report(reason) } }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Hide everything from this person?", isPresented: $showBlock, titleVisibility: .visible) {
            Button("Block", role: .destructive) { Task { await block() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You won't see their skies on this phone. They won't be told.")
        }
        .alert(thanks ?? "", isPresented: Binding(get: { thanks != nil }, set: { if !$0 { thanks = nil } })) {
            Button("OK") {}
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    CountryFlag(code: sky.countryCode, size: 26)
                    Text(sky.city)
                        .font(.csTitle)
                        .foregroundStyle(Color.csInk)
                }
                Text([sky.region, CountryFlag.name(for: sky.countryCode)].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: ", "))
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
                if let away = SkyText.distanceFromHome(sky, home: env.homeCity.city) {
                    Label(away, systemImage: "house.fill")
                        .font(.csCaption)
                        .foregroundStyle(Color.csInkMuted)
                }
                HStack(spacing: 8) {
                    HazeChip(level: sky.hazeLevel)
                    Text("Posted \(SkyText.postedAgo(sky.createdAt))")
                        .font(.csCaption)
                        .foregroundStyle(Color.csInkMuted)
                    if sky.isSample { SampleBadge() }
                }
                .padding(.top, 4)
            }
            Spacer()
            Menu {
                Button { showReport = true } label: { Label("Report", systemImage: "flag") }
                Button(role: .destructive) { showBlock = true } label: { Label("Block this person", systemImage: "hand.raised") }
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuStyle(.button)
            .buttonStyle(CSGlassButtonStyle())
            .accessibilityLabel("More options")
        }
    }

    private func report(_ reason: ReportReason) async {
        do {
            try await env.skies.report(skyID: sky.id, reason: reason.title)
            thanks = "Thanks for telling us. We'll take a look."
        } catch {
            thanks = error.localizedDescription
        }
    }

    private func block() async {
        await env.skies.block(authorID: sky.authorId)
        onBlocked()
        dismiss()
    }
}

enum ReportReason: String, CaseIterable, Identifiable {
    case personal, offensive, notSky, spam
    var id: String { rawValue }
    var title: String {
        switch self {
        case .personal: "Shows a face or personal info"
        case .offensive: "Offensive or unsafe"
        case .notSky: "Not a sky photo"
        case .spam: "Spam or misleading"
        }
    }
}

/// The sky photo with city, haze level and date printed over it (bold, white, bottom left).
struct SkyPhoto: View {
    let sky: Sky
    var url: URL?
    var compact = false

    var body: some View {
        RoundedRectangle(cornerRadius: compact ? 16 : CSRadius.inner, style: .continuous)
            .fill(LinearGradient(colors: [sky.hazeLevel.color.opacity(0.55), sky.hazeLevel.color.opacity(0.2)],
                                 startPoint: .top, endPoint: .bottom))
            .aspectRatio(compact ? 1 : 3 / 4, contentMode: .fit)
            .overlay {
                if let url {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image { image.resizable().scaledToFill() }
                        else if phase.error == nil { ProgressView() }
                    }
                } else if sky.isSample {
                    Image(systemName: sky.hazeLevel.symbol)
                        .font(.system(size: compact ? 24 : 56, weight: .bold))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .overlay(alignment: .bottomLeading) {
                if !compact {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(sky.city).font(.system(.title2, design: .rounded, weight: .heavy))
                        Text(sky.hazeLevel.title).font(.system(.headline, design: .rounded, weight: .bold))
                        Text(sky.createdAt.formatted(date: .abbreviated, time: .shortened)).font(.csCaption)
                    }
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: 6, y: 2)
                    .padding(16)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: compact ? 16 : CSRadius.inner, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(SkyText.spokenSummary(sky))
    }
}

struct HazeChip: View {
    let level: HazeLevel
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(level.color).frame(width: 9, height: 9)
            Text(level.title).font(.system(.footnote, design: .rounded, weight: .bold))
        }
        .foregroundStyle(Color.csInk)
        .padding(.horizontal, 10)
        .frame(minHeight: 26)
        .background(Color.csSurface, in: Capsule())
    }
}

struct SampleBadge: View {
    var body: some View {
        Text("Sample")
            .font(.system(.caption2, design: .rounded, weight: .heavy))
            .foregroundStyle(Color.csOnSecondaryFill)
            .padding(.horizontal, 8)
            .frame(minHeight: 20)
            .background(Color.csSecondaryFill, in: Capsule())
    }
}
