import SwiftUI

// "Your letter" (Figma 08): your city, the weather there, and a sheet of paper to write on.
// While you type, the pills and the button step aside so the paper keeps its room above the keyboard.

struct WriteLetterView: View {
    @Bindable var model: PostSkyModel
    var onSend: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var isWriting = false
    @State private var choosingCity = false

    var body: some View {
        VStack(spacing: 17) {
            topBar
            if !isWriting { pills }
            paper
            if !isWriting { sendButton }
        }
        .padding(.horizontal, CSSpace.xl)
        .padding(.top, CSSpace.xs)
        .padding(.bottom, CSSpace.m)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: isWriting)
        .sheet(isPresented: $choosingCity) { CityPickerSheet(model: model) }
    }

    private var topBar: some View {
        ZStack {
            // With very large text there is no room for the title and "Done" side by side.
            if !(isWriting && textSize.isAccessibilitySize) {
                Text("Your letter")
                    .font(.csSubtitle)
                    .foregroundStyle(Color.csInk)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .padding(.horizontal, 52)       // stays clear of the round button
                    .accessibilityAddTraits(.isHeader)
            }
            HStack {
                SheetRoundButton(icon: .back, label: "Back") { model.back() }
                Spacer()
                if isWriting {
                    Button("Done") { isWriting = false }
                        .font(.csButton)
                        .foregroundStyle(Color.csPrimary)
                        .frame(minWidth: 44, minHeight: 44)
                }
            }
        }
        .padding(.horizontal, -CSSpace.xs)      // the round button sits 16 from the edge, the paper 24
    }

    // MARK: City and weather

    private var pills: some View {
        // Next to each other, or under each other when the text is very large.
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: CSSpace.xs)) : AnyLayout(HStackLayout(spacing: 17))
        return layout {
            Button { choosingCity = true } label: {
                HStack(spacing: 10) {
                    CSIcon(.pin, size: 26).foregroundStyle(Color.csPrimary)
                    Text(model.city?.name ?? String(localized: "Choose your city"))
                        .foregroundStyle(Color.csInk)
                }
                .modifier(LetterPill())
            }
            .buttonStyle(PressableStyle())
            .accessibilityHint("Changes the city on your letter")

            Text(model.weatherLine)
                .foregroundStyle(Color.csInkMuted)
                .modifier(LetterPill())
        }
    }

    // MARK: Paper

    private var paper: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text(LetterText.greeting)
                    .font(.csLetter)
                    .lineLimit(2).minimumScaleFactor(0.6)      // gets smaller before a word is broken in two
                    .padding(.top, 42)
                Spacer(minLength: CSSpace.s)
                if let photo = model.previewImage {
                    PhotoStamp { Image(uiImage: photo).resizable().scaledToFill() }
                        .frame(width: 94, height: 118)
                        .rotationEffect(.degrees(5.6))
                        .padding(.top, 16)
                        .padding(.trailing, -7)
                        .accessibilityElement()
                        .accessibilityLabel("Your sky photo")
                }
            }
            LetterEditor(text: $model.letter, isEditing: $isWriting)
                .frame(maxHeight: .infinity)
            Text("\(LetterText.length(model.letter)) / \(LetterText.limit)")
                .font(.csCaption)
                .foregroundStyle(PaperInk.muted)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.vertical, CSSpace.xs)
                .accessibilityLabel("\(LetterText.length(model.letter)) of \(LetterText.limit) characters")
        }
        .foregroundStyle(PaperInk.letter)
        .padding(.horizontal, CSSpace.xl)
        .background { PaperSheet() }
    }

    private var sendButton: some View {
        Button {
            // No city yet? Ask for it first. It is the one thing a letter can't go without.
            if model.city == nil { choosingCity = true } else { onSend() }
        } label: {
            if model.isSubmitting {
                ProgressView().tint(Color.csPrimaryForeground)
            } else {
                Text("Seal and send").lineLimit(1).minimumScaleFactor(0.6)      // one line, to leave room for the paper
            }
        }
        .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
        .shadow(color: Color(csHex: 0x8F3E14).opacity(0.3), radius: 10, y: 8)
        .disabled(model.isSubmitting)
        .accessibilityLabel(model.isSubmitting ? "Sending" : "Seal and send")
    }
}

/// The two see-through white pills above the paper.
private struct LetterPill: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.csBody.bold())
            .lineLimit(1).minimumScaleFactor(0.7)
            .padding(.horizontal, CSSpace.s)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.csBackground.opacity(0.8), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
