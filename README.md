# FlipLeaf — Android Manga Reader & Creator Studio (Flutter)

**FlipLeaf** is an ad-free Android app built with Flutter for reading and publishing manga, comics, and novels. Built to avoid popup-heavy websites and give indie creators a straightforward way to upload their own chapters.

- **Download APK (Landing Page):** [arpitpandey-21.github.io/flipleaf-app](https://arpitpandey-21.github.io/flipleaf-app/)
- **Direct Releases:** [GitHub Releases](https://github.com/Arpitpandey-21/flipleaf-app/releases)

---

## Features

- **Zero Ads & Popups:** Clean, matte dark-mode reading interface with no redirects.
- **Fast Chapter Streaming:** Cover art and chapter PDFs load directly from Cloudinary CDN.
- **Creator Studio:** Authenticated users can publish new series, upload covers, and add chapters straight from the app.
- **Account & Auth:** Email OTP verification and stateless JWT authentication backed by a Spring Boot REST API.

---

## Tech Stack

- **Framework & Language:** Flutter, Dart
- **Networking & Auth:** REST API integration, JWT Bearer Token storage
- **Media Delivery:** Cloudinary CDN (PDF chapters & cover images)
- **Backend:** Java Spring Boot + Aiven MySQL (Dockerized on Render)
- **Distribution:** Signed Android Release APK via GitHub Releases + GitHub Pages (`index.html`)

---

## Getting Started (Local Setup)

### Prerequisites
- Flutter SDK (3.x+)
- Android Studio / Android SDK
- An Android device or emulator

### Run Locally

```bash
git clone [https://github.com/Arpitpandey-21/flipleaf-app.git](https://github.com/Arpitpandey-21/flipleaf-app.git)
cd flipleaf-app
flutter pub get
flutter run

BUILD RELEASE APK
flutter build apk --release

For smaller, architecture-specific APKs (~25–30 MB instead of ~75 MB):
flutter build apk --split-per-abi
