# OpenPad AI — 100% Free, Ad-Supported AI Writing Pad (iPad & Android)

An open, copyright-safe, cross-platform writing pad designed for **iPad (`.ipa`)**, **Android Tablets (`.apk` / `.aab`)**, and **Desktop/Web**.
**100% free for all users** — monetized ethically with non-intrusive ads (Google AdMob) instead of paywalls or subscriptions.

---

## How to Download & Install

### Option 1: Download Ready-to-Install App Builds (No Coding Needed)
Every push to this repository automatically builds both Android and iPad packages via GitHub Actions:
1. Open the **[Actions](../../actions)** tab at the top of this GitHub repository.
2. Click the latest **Build OpenPad AI (Android APK & iPad IPA)** workflow run.
3. Scroll down to **Artifacts** and download:
   * **`openpad-ai-android-apk`** — Unzip and install `app-release.apk` on any Android tablet or phone.
   * **`openpad-ai-ipad-ipa`** — Unzip `openpad-ai-ipad-unsigned.ipa` and install on iPad via AltStore / Sideloadly (or sign for TestFlight / App Store).

### Option 2: Clone Source Code
```bash
git clone https://github.com/arunjyotisarmarsece24-jpg/openpad-ai-.git
cd openpad-ai-
```

---

## Core Features
1. **Smooth Vector Writing Pad:** Pressure/velocity-ready ink strokes stored as vector paths (infinite zoom, zero pixelation).
2. **Circle-to-Action:** Circle any handwritten word to open a floating action bar:
   - **Search with AI:** Sends the recognized word + context to AI search/explanation.
   - **Attach Paperclip Note:** Adds a small paperclip sticker anchored to that word.
3. **Hidden Paperclip Notes (Clean Page):** Notes and AI links stay **hidden** while writing. Tap the word or its paperclip icon to pop open the mini note and AI link.
4. **AI Handwriting Detection & Print Mode:** Convert handwriting to clean printed text using **free, commercial-safe SIL OFL fonts** (e.g., *Roboto*, *Merriweather*, *Caveat*, *Patrick Hand*, *JetBrains Mono*) for reading or PDF printing.
5. **100% Free + Ethical Ad Monetization:**
   - **Top/Bottom thin banner** only on the notebook library screen (or collapsible toolbar), **never** covering the writing canvas.
   - **Rewarded Ads (Optional):** Users can watch a short ad to unlock extra cloud AI queries—everything else (unlimited notebooks, fonts, paperclip notes, offline handwriting recognition) stays **free forever**.

---

## Why This Avoids Copyright Strikes
* **Original Code & UI:** Built from scratch under the **MIT License** (`LICENSE`).
* **Fonts:** Uses **SIL Open Font License (OFL)** fonts (free for commercial apps).
* **Icons:** Uses built-in Flutter Material/Cupertino icons (MIT/BSD licensed).
* **On-Device AI:** Uses Google ML Kit Digital Ink (free, offline) + Apple Vision (built into iPadOS).

---

## How to Run & Build (`.apk` for Android & `.ipa` for iPad)

### Step 1: Install Flutter (Free)
1. Download the Flutter SDK for Windows: https://docs.flutter.dev/get-started/install/windows
2. Add `flutter\bin` to your Windows `PATH`.
3. Verify in PowerShell:
   ```powershell
   flutter doctor
   ```

### Step 2: Initialize Platform Folders & Run Prototype
Inside `C:\Users\arunj\Desktop\Arunjyoti_Sarma_all_For_Research\Project_with_Updesh_sir`:
```powershell
flutter create . --project-name openpad_ai
flutter pub get
flutter run
```
*(Running `flutter create .` generates the `android/`, `ios/`, and `web/` folders around the `lib/` starter code already provided here.)*

### Step 3: Build `.apk` (Android) & `.ipa` (iPad)
* **Android `.apk`:**
  ```powershell
  flutter build apk --release
  ```
  Output: `build/app/outputs/flutter-apk/app-release.apk`
* **iPad `.ipa`:**
  * On a Mac with Xcode: `flutter build ipa --release`
  * On Windows (no Mac needed for building): Connect this repo to **Codemagic** or **GitHub Actions (macOS runner)** to build signed `.ipa` files for TestFlight / App Store.

---

## Turning On Real AdMob Ads (When Ready to Publish)
1. Create a free **Google AdMob** account and register your Android + iOS app IDs.
2. Uncomment `google_mobile_ads` in `pubspec.yaml`.
3. Add your AdMob App ID to `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`.
4. Replace the test IDs in `lib/services/ad_service.dart` with your real Ad Unit IDs.
