import SwiftUI

// "How's your sky?" (Figma 07): ten choices with the painted icons. Pick the closest one.

struct ConditionStepView: View {
    @Bindable var model: PostSkyModel

    @Environment(\.dynamicTypeSize) private var textSize

    /// Two next to each other, or one per line when the text is very large.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10), count: textSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        VStack(spacing: CSSpace.m) {
            ZStack(alignment: .top) {
                VStack(spacing: 6) {
                    Text("How’s your sky?")
                        .font(.csTitle).csTightHeading()
                        .foregroundStyle(Color.csInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("Pick the closest one")
                        .font(.csCaption)
                        .foregroundStyle(Color.csInkMuted)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 50)
                .frame(maxWidth: .infinity)
                HStack {
                    SheetRoundButton(icon: .back, label: "Back") { model.back() }
                    Spacer()
                }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.top, CSSpace.xs)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(SkyCondition.allCases) { choice($0) }
                }
                .padding(.horizontal, CSSpace.xl)
                .padding(.vertical, 4)          // room for the glow around the chosen one
            }
            .scrollBounceBehavior(.basedOnSize)

            Button("Write your letter") { model.next() }
                .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
                .disabled(!model.canGoOn)
                .padding(.horizontal, CSSpace.xl)
                .padding(.bottom, CSSpace.m)
        }
        .sensoryFeedback(.selection, trigger: model.condition)
    }

    private func choice(_ condition: SkyCondition) -> some View {
        let chosen = model.condition == condition
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return Button { model.condition = condition } label: {
            VStack(spacing: 6) {
                ConditionIcon(condition: condition, size: 52).frame(height: 48)
                Text(condition.title)
                    .font(chosen ? .csBody.bold() : .csBody)
                    .foregroundStyle(chosen ? Color.csInkMuted : Color.csInk)
                    .multilineTextAlignment(.center)
            }
            .padding(CSSpace.xs)
            .frame(maxWidth: .infinity, minHeight: 100)
            .background(chosen ? Color.csSurface : Color.csBackground, in: shape)
            .overlay(shape.strokeBorder(chosen ? Color.csPrimary : Color.csBorder, lineWidth: 1.5))
            .shadow(color: Color.csPrimary.opacity(chosen ? 0.35 : 0), radius: 4)
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}
