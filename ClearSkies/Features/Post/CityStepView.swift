import SwiftUI

// Pick the city on your letter, by tapping "Use my location" or by searching. It opens from the city pill.
// City level only: we store the city centre, never an address. The phone's exact location is used once to
// find the nearest city, then dropped.

struct CityPickerSheet: View {
    @Bindable var model: PostSkyModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var searching: Bool

    var body: some View {
        VStack(spacing: CSSpace.m) {
            ZStack {
                Text("Where are you?")
                    .font(.csSubtitle)
                    .foregroundStyle(Color.csInk)
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    Spacer()
                    SheetRoundButton(icon: .close, label: "Close") { dismiss() }
                }
            }

            Button {
                searching = false
                Task {
                    await model.detectCity()
                    if model.locationMessage == nil { dismiss() }      // found it
                }
            } label: {
                if model.isLocating {
                    HStack(spacing: 8) { ProgressView(); Text("Finding your city…") }
                } else {
                    Label("Use my location", systemImage: "location.fill")
                }
            }
            .buttonStyle(CSButtonStyle(kind: .secondary, fullWidth: true))
            .disabled(model.isLocating)

            if let message = model.locationMessage {
                Text(message)
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Color.csInkMuted)
                    .accessibilityHidden(true)
                TextField("Search your city", text: $model.cityQuery)
                    .font(.csBody)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .focused($searching)
                    .submitLabel(.search)
            }
            .padding(.horizontal, 18)
            .frame(minHeight: 56)
            .background(Color.csBackground, in: RoundedRectangle(cornerRadius: CSRadius.input, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: CSRadius.input, style: .continuous)
                .strokeBorder(searching ? Color.csPrimary : Color.csBorder, lineWidth: 2))

            if let city = model.city, model.cityQuery.isEmpty {
                selectedRow(city)
            }

            ScrollView {
                LazyVStack(spacing: CSSpace.xs) {
                    ForEach(model.results) { city in
                        Button {
                            model.city = city
                            model.cityQuery = ""
                            dismiss()
                        } label: {
                            CityRow(city: city, selected: model.city == city)
                        }
                        .buttonStyle(.plain)
                    }
                    if !model.cityQuery.isEmpty && model.results.isEmpty {
                        Text("No city found. Try a bigger city nearby.")
                            .font(.csBody)
                            .foregroundStyle(Color.csInkMuted)
                            .padding(.top, CSSpace.l)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)

            Label("City level only. We never save where you are exactly.", systemImage: "lock.fill")
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
        }
        .padding(CSSpace.m)
        .padding(.top, CSSpace.xs)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.csBackground)
    }

    private func selectedRow(_ city: City) -> some View {
        CityRow(city: city, selected: true)
    }
}

struct CityRow: View {
    let city: City
    var selected = false
    /// A word on the right, for example "Save".
    var action: LocalizedStringKey? = nil

    var body: some View {
        HStack(spacing: CSSpace.s) {
            CountryFlag(code: city.countryCode, size: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(city.name)
                    .font(.system(.body, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.csInk)
                Text([city.region, CitySearch.countryName(city.countryCode)].compactMap { $0 }.joined(separator: ", "))
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
            }
            Spacer()
            if let action {
                Text(action).font(.csCaption).foregroundStyle(Color.csPrimary)
            }
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.csAccent)
            }
        }
        .padding(.horizontal, CSSpace.m)
        .frame(minHeight: 60)
        .background(Color.csSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .strokeBorder(selected ? Color.csAccent : .clear, lineWidth: 2))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}
