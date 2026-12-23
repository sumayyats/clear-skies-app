import SwiftUI

// The "brain" of the Post your sky flow (the ViewModel in MVVM). It remembers what the
// person picked on each step and decides when they can go on. The screens only draw it.

@Observable
final class PostSkyModel {
    /// photo = take or choose it, condition = how the sky looks, letter = the words, sent = all done.
    enum Step: Int { case photo, condition, letter, sent }

    var step: Step = .photo

    // Photo
    var photoJPEG: Data?          // small, metadata-free copy that gets uploaded
    var previewImage: UIImage?
    var photoVersion = 0          // bumps each time a new photo arrives (plays a haptic)

    // City. Starts as your home city; tap its pill on the letter to change it.
    var cityQuery = ""
    var city: City? { didSet { if city != oldValue { weather = nil } } }
    let search = CitySearch.bundled

    // Sky and letter
    var condition: SkyCondition?
    var letter = ""

    /// The weather in the city right now, saved with the post. Nil when it couldn't be loaded.
    private(set) var weather: PlaceWeather?
    @ObservationIgnored private let getWeather: (City) async -> PlaceWeather?

    // Sending
    var isSubmitting = false
    var errorMessage: String?

    // "Use my location": finds the nearest city. The exact position is never kept.
    var isLocating = false
    var locationMessage: String?

    init(getWeather: @escaping (City) async -> PlaceWeather? = { city in
        try? await OpenMeteoWeather().place(lat: city.lat, lng: city.lng)
    }) {
        self.getWeather = getWeather
    }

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

    func loadWeather() async {
        guard let asked = city, weather == nil else { return }
        let answer = await getWeather(asked)
        if city == asked { weather = answer }       // the city may have changed while we waited
    }

    /// "8° Cloudy": the temperature we looked up, and the sky you picked.
    var weatherLine: String {
        let sky = condition?.spokenName ?? ""
        guard let weather else { return sky }
        return "\(LocalWeatherPill.temperature(weather.now.temperatureC)) \(sky)"
    }

    var canGoOn: Bool {
        switch step {
        case .photo: photoJPEG != nil
        case .condition: condition != nil
        case .letter: city != nil && !isSubmitting && LetterText.length(letter) <= LetterText.limit
        case .sent: false
        }
    }

    func back() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    /// Photo to condition, condition to letter. The letter goes on by being sent.
    func next() {
        guard canGoOn, step != .letter, let following = Step(rawValue: step.rawValue + 1) else { return }
        step = following
    }

    /// Takes the original photo, shrinks it and strips its metadata.
    func usePhoto(_ data: Data) {
        do {
            let jpeg = try ImageProcessor.prepareForUpload(data)
            photoJPEG = jpeg
            previewImage = UIImage(data: jpeg)
            photoVersion += 1
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Back to "no photo yet", so the camera shows again.
    func clearPhoto() {
        photoJPEG = nil
        previewImage = nil
    }

    /// Seals and sends. Returns true when it worked. The letter may be empty: a photo alone is fine.
    func submit(using repository: SkyRepository) async -> Bool {
        guard canGoOn, let photoJPEG, let city, let condition else { return false }
        isSubmitting = true
        defer { isSubmitting = false }
        let words = letter.trimmingCharacters(in: .whitespacesAndNewlines)
        let draft = NewSky(city: city, condition: condition,
                           note: words.isEmpty ? nil : words,
                           aqi: weather?.airQuality, temperatureC: weather?.now.temperatureC,
                           photoJPEG: photoJPEG, thumbJPEG: try? ImageProcessor.thumbnail(photoJPEG))
        do {
            try await repository.create(draft)
            step = .sent
            return true
        } catch {
            errorMessage = Problem.sentence(for: error)      // your letter stays, so you can send it again
            return false
        }
    }
}
