# AuraSafe SOS — Women Safety SOS Mobile Application

A Flutter + Firebase mobile application designed to help women send instant emergency SOS alerts with live GPS coordinates via secure email notifications, alongside assistive accelerometer/gyroscope drop and shake detection.

---

## Features Implemented

1. **Emergency SOS Button**: Large pulsing red SOS button on the Home Dashboard that immediately acquires GPS coordinates and sends an SOS email to all registered emergency contacts.
2. **Automatic Phone Drop Detection**: Uses accelerometer + gyroscope (`sensors_plus`) to detect free-fall followed by impact/tumble, launching a configurable countdown (default 10s) with **"I'm Safe"** and **"Send SOS Now"** actions.
3. **Shake Detection**: Counts repeated strong shake peaks in a sliding window and triggers the SOS confirmation countdown.
4. **Secure Email Notifications**: Firebase Cloud Function (`sendSosEmail`) sends formatted alerts with subject `EMERGENCY SOS ALERT - IMMEDIATE ATTENTION REQUIRED`, user name, alert type, timestamp, GPS coordinates, and Google Maps link. SMTP credentials are stored in Firebase Secrets — never inside the Flutter app.
5. **Emergency Contacts & User Profile**: Full CRUD for trusted email contacts with email validation, stored per user in Cloud Firestore.
6. **Safety Settings & Test Mode**: Toggle drop/shake detection, adjust sensitivity (`Low`, `Medium`, `High`), set countdown duration (`5–20s`), and run **Test SOS** without sending real emails.
7. **Alert History**: View past alerts (`Sent`, `Test`, `Cancelled`, `Failed`) with clickable Google Maps links.

---

## Safety & Limitation Notice

- Sensor-based drop and shake detection are assistive features and **cannot guarantee detection of every emergency**.
- Android battery optimization or OS background suspension may pause sensor streams when the app is not in the foreground.
- Always use the manual **TAP FOR SOS** button whenever possible.
- Test SOS mode simulates the countdown and GPS lookup without emailing contacts.

---

## Step-by-Step Setup & Execution

### 1. Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>=3.3.0`)
- Android Studio / Android SDK & a physical Android smartphone (sensors & GPS work best on real hardware)
- Node.js (`>=20`) & [Firebase CLI](https://firebase.google.com/docs/cli)

### 2. Initialize Flutter Platform Files & Dependencies
Since this repository contains the complete `lib/`, `test/`, `android/app/src/main/AndroidManifest.xml`, `functions/`, and `pubspec.yaml`, run the following from the project root to generate any missing Android/Gradle wrapper files and install packages:

```bash
flutter create . --platforms=android
flutter pub get
```

*(If `flutter create` asks or overwrites `AndroidManifest.xml`, ensure the permissions in `android/app/src/main/AndroidManifest.xml` are preserved.)*

### 3. Configure Firebase
1. Create a Firebase project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable **Authentication** -> **Email/Password**.
3. Create a **Cloud Firestore** database.
4. Register an **Android app** in Firebase with your `applicationId` (check `android/app/build.gradle` or `build.gradle.kts`, e.g., `com.example.women_safety_sos`).
5. Download `google-services.json` and place it in `android/app/google-services.json`.
6. Deploy Firestore rules:
   ```bash
   firebase login
   firebase use --add
   firebase deploy --only firestore:rules
   ```

### 4. Deploy the Secure Email Cloud Function
1. Install function dependencies:
   ```bash
   cd functions
   npm install
   cd ..
   ```
2. Set your SMTP credentials as Firebase Secrets (for example, a Gmail App Password):
   ```bash
   firebase functions:secrets:set SMTP_USER
   firebase functions:secrets:set SMTP_PASS
   ```
3. Deploy the Cloud Function:
   ```bash
   firebase deploy --only functions
   ```

### 5. Run on a Real Android Smartphone
1. Enable **USB Debugging** on your Android phone and connect it via USB.
2. Verify connection:
   ```bash
   flutter devices
   ```
3. Run the app:
   ```bash
   flutter run
   ```
4. Test safely first:
   - Register an account and add at least one emergency contact email.
   - Go to **Safety Settings -> Run Test SOS** to verify countdown and GPS without sending real emails.
   - Enable **Safety Monitoring** on the Home Dashboard and grant Location & Notification permissions when prompted.
