import SwiftUI

// The "brain" of the Post your sky flow (the ViewModel in MVVM). It remembers what the
// person picked on each step and decides when Next is allowed. The screens only draw it.

@Observable
final class PostSkyModel {
    /// capture = take or choose the photo AND pick how the sky looks (swipe the tags).
    enum Step: Int, CaseIterable {
        case capture, city, details, thanks
    }

    static let noteLimit = 400      // the database allows 400 too (migration_004)

    var step: Step = .capture

    // Photo
    var photoJPEG: Data?          // small, metadata-free copy that gets uploaded
    var previewImage: UIImage?
    var isProcessingPhoto = false
    var photoVersion = 0          // bumps each time a new photo arrives (plays the "Sky!" sticker)

    // City
    var cityQuery = ""
    var city: City?
    let search = CitySearch.loadBundled()

    // Haze and extras
    var haze: SkyCondition?
    var note = ""
    var tags: Set<SkyTag> = []
    var aqiText = ""

    // Sending
    var isSubmitting = false
    var errorMessage: String?

    // "Use my location": finds the nearest city. The exact position is never kept.
    var isLocating = false
    var locationMessage: String?

    var results: [City] { search.search(cityQuery) }

    func detectCity() async {
        isLocating = true
        locationMessage = nil
        defer { isLocating = false }
        do {
            city = try await CityLocator.currentCity(in: search)
            cityQuery = ""
        } catch {
            locationMessage = CityLocator.message(for: error)
        }
    }

    /// AQI is optional. Empty is fine; otherwise it must be a whole number from 0 to 1000.
    var aqi: Int? {
        let trimmed = aqiText.trimmingCharacters(in: .whitespaces)
        guard let value = Int(trimmed), (0...1000).contains(value) else { return nil }
        return value
    }

    var aqiIsValid: Bool { aqiText.trimmingCharacters(in: .whitespaces).isEmpty || aqi != nil }

    var canGoNext: Bool {
        switch step {
        case .capture: photoJPEG != nil && haze != nil && !isProcessingPhoto
        case .city: city != nil
        case .details: note.count <= Self.noteLimit && aqiIsValid && !isSubmitting
        case .thanks: false
        }
    }

    /// "Step 2 of 3"
    var stepNumber: Int { step.rawValue + 1 }
    static let stepCount = 3

    func back() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    func next() {
        guard canGoNext, let following = Step(rawValue: step.rawValue + 1) else { return }
        step = following
    }

    /// Takes the original photo, shrinks it and strips its metadata.
    func usePhoto(_ data: Data) {
        isProcessingPhoto = true
        defer { isProcessingPhoto = false }
        do {
            let jpeg = try ImageProcessor.prepareForUpload(data)
            photoJPEG = jpeg
            previewImage = UIImage(data: jpeg)
            photoVersion += 1
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Back to "no photo yet", so Take a photo / Choose a photo show again.
    func clearPhoto() {
        photoJPEG = nil
        previewImage = nil
    }

    /// Sends the sky. Returns true when it worked.
    func submit(using repository: SkyRepository) async -> Bool {
        guard let photoJPEG, let city, let haze else { return false }
        isSubmitting = true
        defer { isSubmitting = false }
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let draft = NewSky(city: city, condition: haze,
                           note: trimmedNote.isEmpty ? nil : trimmedNote,
                           aqi: aqi, tags: tags, photoJPEG: photoJPEG)
        do {
            try await repository.create(draft)
            step = .thanks
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
