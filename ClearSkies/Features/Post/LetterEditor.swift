import SwiftUI
import UIKit
import QuartzCore

// Where you type the letter: typewriter words sitting on ruled lines.
// SwiftUI's own text editor can't promise that every line is exactly as tall as the lines drawn behind it
// (an emoji or another alphabet changes the height). Apple's UITextView can, so we borrow that one.

struct LetterEditor: UIViewRepresentable {
    @Binding var text: String
    @Binding var isEditing: Bool        // true while the keyboard is up; set it to false to put it away
    @Environment(\.dynamicTypeSize) private var typeSize      // so the words resize when the setting changes

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> RuledTextView {
        let view = RuledTextView()
        view.delegate = context.coordinator
        view.backgroundColor = .clear
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.alwaysBounceVertical = false
        view.showsVerticalScrollIndicator = false
        view.tintColor = UIColor(Color.csPrimary)
        view.accessibilityLabel = String(localized: "Your letter")
        view.accessibilityHint = String(localized: "Optional. Up to \(LetterText.limit) characters.")
        // Take the space we are given instead of growing with the text.
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.show(text)
        return view
    }

    func updateUIView(_ view: RuledTextView, context: Context) {
        context.coordinator.parent = self
        if view.text != text || view.shownSize != typeSize {
            view.shownSize = typeSize
            view.show(text)
        }
        if !isEditing && view.isFirstResponder { view.resignFirstResponder() }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: LetterEditor
        init(_ parent: LetterEditor) { self.parent = parent }

        func textViewDidBeginEditing(_ textView: UITextView) { parent.isEditing = true }
        func textViewDidEndEditing(_ textView: UITextView) { parent.isEditing = false }

        func textViewDidChange(_ textView: UITextView) {
            // "Marked" text is a word still being composed (Chinese, Japanese...): wait until it is finished.
            if textView.markedTextRange == nil {
                let fitting = LetterText.limited(textView.text)
                if fitting != textView.text { (textView as? RuledTextView)?.show(fitting) }
                textView.typingAttributes = RuledTextView.style
            }
            parent.text = textView.text
        }
    }
}

/// A text view with thin lines under the words. The lines scroll with the text.
final class RuledTextView: UITextView {
    var shownSize: DynamicTypeSize?
    private let rules = CAShapeLayer()

    /// The distance between two lines: 40 pt, more when the person uses larger text.
    /// With very large text the lines sit closer together (27 instead of 40, before growing), so more of them fit.
    static var pitch: CGFloat {
        let isHuge = UIApplication.shared.preferredContentSizeCategory.isAccessibilityCategory
        return UIFontMetrics(forTextStyle: .body).scaledValue(for: isHuge ? 27 : 40)
    }

    static var style: [NSAttributedString.Key: Any] {
        let plain = UIFont(name: LetterFont.name, size: 17) ?? .systemFont(ofSize: 17)
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = pitch
        paragraph.maximumLineHeight = pitch
        return [.font: UIFontMetrics(forTextStyle: .body).scaledFont(for: plain),
                .foregroundColor: UIColor(PaperInk.letter),
                .paragraphStyle: paragraph]
    }

    func show(_ text: String) {
        attributedText = NSAttributedString(string: text, attributes: Self.style)
        typingAttributes = Self.style
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if rules.superlayer == nil {
            rules.strokeColor = UIColor(PaperInk.rule).withAlphaComponent(0.7).cgColor
            rules.lineWidth = 1
            layer.insertSublayer(rules, at: 0)
        }
        let path = CGMutablePath()
        let height = max(contentSize.height, bounds.height)
        // Each line sits just under its row of words.
        for y in stride(from: Self.pitch - 2, to: height, by: Self.pitch) {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: bounds.width, y: y))
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)       // no fading while you type
        rules.path = path
        CATransaction.commit()
    }
}
