import SwiftUI
import CoreLocation

// MARK: - Location Manager
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    @Published var lat: Double = 0
    @Published var lon: Double = 0

    override init() {
        super.init()
        manager.delegate = self
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.first else { return }
        DispatchQueue.main.async {
            self.lat = loc.coordinate.latitude
            self.lon = loc.coordinate.longitude
        }
    }
}

// MARK: - Prayer Model
struct PrayerResponse: Codable {
    let data: DataClass
}
struct DataClass: Codable {
    let timings: [String: String]
}

// MARK: - Main View
struct ContentView: View {

    @StateObject var location = LocationManager()

    @State var timings: [String: String] = [:]
    @State var surahs: [String] = []
    @State var khatma = UserDefaults.standard.integer(forKey: "khatma")

    var body: some View {

        TabView {

            // 🕌 الصلاة
            VStack(spacing: 15) {
                Text("🕌 مواقيت الصلاة")
                    .font(.largeTitle.bold())

                if timings.isEmpty {
                    Text("جاري التحميل...")
                } else {
                    List {
                        ForEach(timings.keys.sorted(), id: \.self) { key in
                            HStack {
                                Text(key)
                                Spacer()
                                Text(timings[key] ?? "")
                            }
                        }
                    }
                }
            }
            .onAppear {
                fetchPrayerTimes()
            }
            .tabItem {
                Text("الصلاة")
            }

            // 📖 القرآن
            VStack(spacing: 15) {
                Text("📖 القرآن الكريم")
                    .font(.title.bold())

                List(surahs, id: \.self) { surah in
                    Text(surah)
                }

                Button("✔ قرأت سورة") {
                    khatma += 1
                    UserDefaults.standard.set(khatma, forKey: "khatma")
                }
                .padding()
                .background(Color.green)
                .foregroundColor(.white)
                .cornerRadius(10)

                Text("الختمة: \(khatma) سورة")
            }
            .onAppear {
                fetchQuran()
            }
            .tabItem {
                Text("القرآن")
            }

            // 🔁 الختمة
            VStack(spacing: 20) {
                Text("🔁 تقدم الختمة")
                    .font(.title.bold())

                Text("\(khatma)")
                    .font(.system(size: 50, weight: .bold))

                Button("إعادة ضبط") {
                    khatma = 0
                    UserDefaults.standard.set(0, forKey: "khatma")
                }
                .padding()
                .background(Color.red)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .tabItem {
                Text("الختمة")
            }
        }
    }

    // MARK: - Prayer API
    func fetchPrayerTimes() {
        let urlString = "https://api.aladhan.com/v1/timings?latitude=\(location.lat)&longitude=\(location.lon)&method=2"

        guard let url = URL(string: urlString) else { return }

        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data else { return }

            if let decoded = try? JSONDecoder().decode(PrayerResponse.self, from: data) {
                DispatchQueue.main.async {
                    self.timings = decoded.data.timings
                }
            }
        }.resume()
    }

    // MARK: - Quran API
    func fetchQuran() {
        let url = URL(string: "https://api.alquran.cloud/v1/surah")!

        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data else { return }

            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let dataArr = json["data"] as? [[String: Any]] {

                let names = dataArr.compactMap { $0["name"] as? String }

                DispatchQueue.main.async {
                    self.surahs = names
                }
            }
        }.resume()
    }
}