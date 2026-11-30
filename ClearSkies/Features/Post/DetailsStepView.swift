import SwiftUI

// Step 4 (all optional): a short note, a few tags, and the air quality number if you know it.

struct DetailsStepView: View {
    @Bindable var model: PostSkyModel
    @FocusState private var focused: Field?

    enum Field { case note, aqi }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.l) {
                StepTitle(title: "A little more?", subtitle: "All optional. Send whenever you're ready.")

                // Your photo as a little polaroid with the sky tag as its caption.
                Polaroid(image: model.previewImage, countryCode: model.city?.countryCode,
                         caption: model.city?.name)
                    .frame(width: 170)
                    .rotationEffect(.degrees(-2))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, CSSpace.xs)

                // Note
                VStack(alignment: .leading, spacing: CSSpace.xs) {
                    fieldLabel("Note")
                    TextField("What do you see or smell?", text: $model.note, axis: .vertical)
                        .lineLimit(3...5)
                        .font(.csBody)
                        .focused($focused, equals: .note)
                        .padding(16)
                        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: CSRadius.input, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: CSRadius.input, style: .continuous)
                            .strokeBorder(focused == .note ? Color.csPrimary : Color.csBorder, lineWidth: 2))
                    Text("\(model.note.count)/\(PostSkyModel.noteLimit)")
                        .font(.csCaption)
                        .foregroundStyle(model.note.count > PostSkyModel.noteLimit ? Color.csAlert : Color.csInkMuted)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }

                // Tags
                VStack(alignment: .leading, spacing: CSSpace.xs) {
                    fieldLabel("Tags")
                    FlowLayout(spacing: 8) {
                        ForEach(SkyTag.allCases) { tag in
                            TagChip(title: tag.title, selected: model.tags.contains(tag)) {
                                if model.tags.contains(tag) { model.tags.remove(tag) } else { model.tags.insert(tag) }
                            }
                        }
                    }
                }

                // AQI
                VStack(alignment: .leading, spacing: CSSpace.xs) {
                    fieldLabel("Air quality (AQI)")
                    TextField("For example 150", text: $model.aqiText)
                        .keyboardType(.numberPad)
                        .font(.csBody)
                        .focused($focused, equals: .aqi)
                        .padding(.horizontal, 16)
                        .frame(height: 56)
                        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: CSRadius.input, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: CSRadius.input, style: .continuous)
                            .strokeBorder(model.aqiIsValid ? (focused == .aqi ? Color.csPrimary : Color.csBorder) : Color.csAlert,
                                          lineWidth: 2))
                    if !model.aqiIsValid {
                        Text("Use a number from 0 to 1000.")
                            .font(.csCaption)
                            .foregroundStyle(Color.csAlert)
                    }
                }
            }
            .padding(CSSpace.m)
            .padding(.bottom, 80)   // room for the floating Send button
        }
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focused = nil }
            }
        }
    }

    private func fieldLabel(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.system(.subheadline, design: .rounded, weight: .semibold))
            .foregroundStyle(Color.csInk)
    }
}

/// A pill you can switch on and off.
struct TagChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if selected { Image(systemName: "checkmark").font(.caption.weight(.bold)) }
                Text(title)
            }
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(selected ? Color.csPrimaryForeground : Color.csInk)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(selected ? Color.csPrimary : Color.csSurface, in: Capsule())
            .overlay(Capsule().strokeBorder(selected ? .clear : Color.csBorder, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
