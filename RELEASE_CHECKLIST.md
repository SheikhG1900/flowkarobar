# FlowKarobar Play Store release checklist

Use this file before publishing FlowKarobar to Google Play. Flowpaisa stays a separate app.

Current package: `com.flowkarobar.app`  
Flowpaisa package: `com.tamatasoft.flowpaisa`  
Firebase project: `flowkarobar`

Items already done are marked `[x]`. Open items are marked `[ ]`.

## 1. App identity

- [x] Android package is `com.flowkarobar.app`
- [x] App label is `FlowKarobar`
- [x] Firebase project is `flowkarobar`
- [x] Drive / Sign-In OAuth clients are FlowKarobar clients, not Flowpaisa
- [ ] Confirm the Play Console listing is a **new** app for `com.flowkarobar.app`, not the existing Flowpaisa listing
- [ ] Keep Flowpaisa (`com.tamatasoft.flowpaisa`) published separately

## 2. Signing keys

- [x] Debug SHA-1 is registered: `8A:E4:26:EF:EC:B5:CE:5D:CD:53:BE:4D:48:BC:56:11:A6:53:26:68`
- [ ] Create a **new** FlowKarobar upload keystore in `private/`
- [ ] Do not reuse Flowpaisa’s `upload-keystore.jks`
- [ ] Put `key.properties` + `upload-keystore.jks` in `private/` and keep them out of git
- [ ] Build a release AAB and confirm it is signed with the new upload key, not the debug key
- [ ] Back up the keystore and passwords somewhere safe

Current gap: `finflow/private` is missing, so release builds still fall back to the debug key.

### Create the upload keystore

```powershell
mkdir private
keytool -genkey -v -keystore private\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `private/key.properties` (do not commit):

```properties
storePassword=<your-keystore-password>
keyPassword=<your-key-password>
keyAlias=upload
```

`android/app/build.gradle` already loads:

- `private/key.properties`
- `private/upload-keystore.jks`

If those files are missing, release builds fall back to debug signing. That fallback is for development only.

## 3. Firebase, Google Drive, Play SHA

- [x] Drive API is enabled on `flowkarobar`
- [x] Debug SHA-1 / SHA-256 are on the `com.flowkarobar.app` Firebase Android app
- [x] `google-services.json` matches the live FlowKarobar Android app
- [ ] Remove Flowpaisa’s Play SHA-256 from FlowKarobar Firebase:  
  `07:CA:73:6E:70:64:92:8E:AD:0F:98:97:CD:9B:9F:BA:AD:9B:5F:47:A1:CC:A9:64:FD:2D:D7:9C:BD:83:C9:59`
- [ ] After the first Play upload, copy **FlowKarobar’s** Play App Signing SHA-1 and SHA-256 into Firebase
- [ ] Re-download `google-services.json` if Firebase adds a new Android OAuth client
- [ ] Test Google Drive connect, backup, restore, and sync on a **Play-signed** install
- [ ] If the OAuth consent screen is still in Testing, publish it or add every tester account
- [ ] For public Drive scopes, complete Google OAuth verification before open production

Debug hashes matching Flowpaisa on this PC is expected. Google Sign-In matches package name + SHA, so the same debug hash on two different packages is fine.

## 4. Deep links and side-by-side install

- [ ] Remove or stop claiming `flowpaisa://share` and `flowpaisa://open` in FlowKarobar
- [ ] Remove `flowpaisa` from the iOS URL schemes if FlowKarobar should not intercept Flowpaisa links
- [ ] Keep `flowkarobar://` as the FlowKarobar scheme
- [ ] Narrow HTTPS App Links so FlowKarobar only claims `/flowkarobar/...`, not the whole `tamatasoft.github.io` host
- [ ] Update `https://tamatasoft.github.io/.well-known/assetlinks.json` to include `com.flowkarobar.app` **and** FlowKarobar’s Play SHA-256
- [ ] Remove Flowpaisa’s `07:CA:73:...` hash from FlowKarobar `website/.well-known/assetlinks.json`
- [ ] Install Flowpaisa and FlowKarobar on the same phone and confirm they open independently

## 5. Store listing and legal pages

- [ ] Create Play Console app: FlowKarobar, package `com.flowkarobar.app`
- [ ] Prepare store title, short description, full description, screenshots, feature graphic, icon
- [ ] Fill Data safety, ads declaration, content rating, target audience
- [ ] Use a live privacy policy URL. Current in-app URL `https://tamatasoft.github.io/flowkarobar/privacy` returns **404**
- [ ] Working privacy page today: `https://flowkarobar.firebaseapp.com/privacy.html`
- [ ] Point the app, Play listing, and website to that live privacy URL, or publish GitHub Pages for `/flowkarobar`
- [ ] Add a live terms page. In-app terms URL `https://tamatasoft.github.io/flowkarobar/terms` is also missing
- [ ] Support email on the listing should match the privacy page

Play listing assets:

- [ ] App icon (1024x1024)
- [ ] Feature graphic (1024x500)
- [ ] Phone screenshots (at least 2)
- [ ] Content rating completed
- [ ] Store listing text completed

## 6. Billing / Premium

Product IDs in code:

- `flowkarobar_premium_monthly`
- `flowkarobar_premium_yearly`
- `flowkarobar_premium_lifetime`

- [ ] Create those products in Play Console and set them Active
- [ ] Add license testers
- [ ] Test purchase, restore, expiry, and premium-gated Drive sync on a Play internal-test build
- [ ] Confirm Windows premium and Android premium do not depend on Flowpaisa product IDs

## 7. Release build QA

- [ ] Bump `pubspec.yaml` version if this first store build should not stay `1.0.0+1` after internal tests
- [ ] Build the bundle:

```powershell
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

- [ ] Install the release build on a real phone
- [ ] Smoke test: create business, transactions, receipts, contacts, voice add, WhatsApp share, backup/restore, Drive sync
- [ ] Test English, Hindi, and Urdu, including RTL amount fields
- [ ] Test upgrade from a previous FlowKarobar debug install, and a fresh install
- [ ] Confirm Flowpaisa data on the same phone is left untouched
- [ ] Check ProGuard release: sign-in, billing, notifications, camera, speech

## 8. First Play upload

- [ ] Upload the AAB to Internal testing first
- [ ] Enable Play App Signing
- [ ] Add testers and install from Play, not from a local APK
- [ ] Re-check Drive sign-in on that Play install
- [ ] Then promote to closed / open / production

## 9. After Play is live

- [ ] Update the website Play button if needed. It already points at `com.flowkarobar.app`
- [ ] Confirm the live listing URL works: `https://play.google.com/store/apps/details?id=com.flowkarobar.app`
- [ ] Keep Flowpaisa and FlowKarobar Firebase projects, SHA lists, and Play listings separate

## Do these first

1. Create the FlowKarobar upload keystore.
2. Fix the privacy/terms URLs.
3. Remove the copied Flowpaisa Play hash and `flowpaisa://` handlers.

After that, Internal testing can start.

## Notes

- Never commit the keystore or `private/key.properties`.
- If the upload keystore is lost, Play updates become much harder. Keep a secure backup.
- Product IDs in code must match Play Console exactly.
- Always test purchases with license testers before going live.
