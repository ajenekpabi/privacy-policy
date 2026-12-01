# Releasing Color Sort to Google Play

Follow in order. Everything marked **YOU** needs your accounts or your details.

## 1. Fill in your details (YOU)
- `lib/app_info.dart`: `developer` and `contactEmail`.
- `store/privacy_policy.html`: your name and email, then host it publicly
  (GitHub Pages works). You need the final URL for Play Console.
- `lib/ads/ad_manager.dart` (top of file): paste your three **real AdMob ad unit IDs**
  (banner, interstitial, rewarded). Until you do, release builds show Google test ads.

## 2. Pick your app id (YOU, permanent)
Use a reverse-domain id such as `com.yourname.colorsort`. It can never change after publishing.
Set `namespace` and `applicationId` in `android/app/build.gradle(.kts)`, and the label in the manifest
(see `android_snippets/AndroidManifest_release.xml`).

## 3. Android project edits
Merge `android_snippets/build.gradle.kts.snippet` (or the Groovy version) into `android/app/`:
- signing from `key.properties`,
- release shrinking (R8) with `proguard-rules.pro` (copy it to `android/app/`),
- `minSdk 23`, and target **API 36** (Google Play's current requirement for new apps/updates; a recent
  `flutter upgrade` handles this, check with `flutter doctor`),
- the AdMob **app id** placeholder: Google's test id for debug, **your real id** for release
  (AdMob > Apps > App settings).

## 4. Icon and launch screen
```
pip install pillow            # only if you want to redraw the artwork
python3 tools/make_icons.py   # optional: artwork is already included
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

## 5. Create your upload key (YOU, once)
Windows (use the keytool that comes with Android Studio's JDK):
```
keytool -genkey -v -keystore C:\Users\YOU\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
Copy `android_snippets/key.properties.example` to `android/key.properties` and fill it in.
Add `android_snippets/gitignore_additions.txt` to your `.gitignore`.
**Back the keystore up somewhere safe.** If you lose it you cannot update the app under the same key.
(Play App Signing lets Google hold the real signing key; this is just your upload key.)

## 6. Test on a real phone
```
flutter test
flutter analyze
flutter run --release
```
Offline checklist (turn on airplane mode, then force-close and reopen the app):
- [ ] App opens straight away
- [ ] Play, finish a level, "Next level" loads a new one
- [ ] Daily Challenge starts and can be finished
- [ ] Hint works (with coins), Undo/Restart work
- [ ] Shop buy/equip work; the "watch a video" buttons say no video is available, and nothing hangs
- [ ] Close and reopen: progress, coins and the level in progress are all still there
Then turn the internet back on: ads appear (test ads in debug, real ads only on a Play-installed build).
Also try: dark/light mode, color-blind mode, each sound switch, a very large font size, a small phone.

## 7. AdMob setup (YOU)
- Create the app and the three ad units. Paste the unit ids (step 1) and the app id (step 3).
- **Privacy & messaging:** create a consent message for European regulations (GDPR) and for US
  state regulations, and publish it for this app. Without a published message the consent form
  can't appear for EEA/UK players.
- After the app is live on Play, link it in AdMob. Real ads can have low fill until it is reviewed.

## 8. Build
Bump `version:` in `pubspec.yaml` for every upload (the number after `+` must go up each time).
```
flutter build appbundle --release
```
The file is `build/app/outputs/bundle/release/app-release.aab`.
(Optional, smaller and harder to reverse: add `--obfuscate --split-debug-info=build/symbols` and keep that folder.)

## 9. Play Console (YOU)
1. Create the app (name, language, Game, Free).
2. Fill **Store listing** from `store/listing.md`; upload `store/icon_512.png`,
   `store/feature_graphic_1024x500.png` and your phone screenshots.
3. **App content**: Privacy policy URL, Ads (yes), App access, Content rating (IARC),
   Target audience, Data safety, Advertising ID. Suggested answers are in `store/listing.md`.
4. Upload the `.aab` to **Internal testing** first and install it from the Play link to check it.
5. **Closed testing**: if your developer account is a personal one created after Nov 2023, Google
   requires a closed test with a minimum number of testers (12 per Google's help page; some pages say 20,
   so check the number shown in your console) opted in for 14 days before you can apply for production.
   Start this as early as you can: it is the longest wait.
6. Apply for **Production** access, then roll out.

## 10. After launch
- Watch **Android vitals** (crashes and ANRs) in Play Console. There is no crash SDK in the app by design:
  it keeps the app offline-first and the privacy form simple. Add one later if you need more detail.
- Reply to reviews; ship fixes with a higher build number.
