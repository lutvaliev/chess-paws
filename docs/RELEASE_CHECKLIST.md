# Chess Paws — Release Checklist (v1.0.0)

Who: **[O]** = owner must do (accounts, money, legal, decisions, store consoles) · **[D]** = developer (Claude) does · **[O+D]** = together.
Release facts: bundle id / application id **`com.chesspaws.app`** on both platforms; version **`1.0.0+1`** (`pubspec.yaml`); **v1 is fully free** — `kUnlockAll = true`, no purchases, no paywall (Stage 8 postponed, D-028). That makes Kids Category / Families review simpler: no in-app purchases to gate or declare.

## 1. Accounts and legal (start first — these take days)

- [ ] **[O]** Apple Developer Program, **$99/year** (personal or organisation; an organisation needs a D-U-N-S number). Answer the EU **DSA trader status** question in App Store Connect.
- [ ] **[O]** Google Play Console, **$25 one-time**. Complete identity verification.
  - **New personal account:** before production you must run a **closed test with at least 12 testers opted in for 14 days in a row**, then apply for production access.
  - **Organisation account:** no 12×14 rule, but a **D-U-N-S number** is required.
- [ ] **[O]** Decide the developer name shown in the stores (person or company) and a support email.
- [ ] **[O]** Fill `[DEVELOPER NAME]`, `[CONTACT EMAIL]`, `[EFFECTIVE DATE]` in `docs/PRIVACY_POLICY_DRAFT.md` and, for the app and the public page, `kDeveloperName`, `kContactEmail`, `kPrivacyEffectiveDate` in `lib/core/config/flags.dart`; ideally a short legal review.
- [ ] **[O+D]** Host the privacy policy at a **public URL** (e.g. GitHub Pages, a simple site). The page is ready: `docs/store/privacy/index.html`, written by `dart run tools/privacy_page.dart` from the in-app text; write it again once the name, address and date are set.
- [ ] **[O]** Support URL (can be a page with the support email).
- [x] **[D]** Privacy policy as an **in-app page** in the parent zone, behind the parental gate, in az/ru/en. No external links in v1.

## 2. Builds

- [ ] **[D]** iOS: build with **Xcode 26 / iOS 26 SDK** (this machine: Xcode 26.3). Set `ITSAppUsesNonExemptEncryption = false` in `Info.plist` (Stage 11, done). Check deployment target (now 13.0), app icon from the Uhu SVG, launch screen, portrait only, `PrivacyInfo.xcprivacy` included in the Runner target.
- [x] **[O]** Install the **Android SDK / Android Studio** on this machine.
- [x] **[D]** First Android build (2026-12-21): target **Android 16, API 36** (required for new apps and updates from 31 Aug 2026). Check `flutter.targetSdkVersion` gives 36, otherwise set it. Compile Stage 7 native parts never built yet: `MainActivity.kt` (recents cover, offline TTS), backup rules, `values-v28`.
- [x] **[D]** **Release blocker** (checked 2026-12-21, repeat after adding or updating a plugin): inspect the **merged release manifest**: no INTERNET permission, no AD_ID, no extra exported components (`http` comes in as a transitive dependency of `audioplayers`). The Play Data safety form waits for this.
- [ ] **[D]** Release build as **Android App Bundle (.aab)**; iOS archive uploaded to App Store Connect.
- [ ] **[D]** Before every store build: `dart run tools/release_check.dart` passes (developer name, contact email and effective date filled in `lib/core/config/flags.dart`; `kShowPlayground = kDebugMode`; `kUnlockAll` as this release needs). Not part of `tools/ci.sh`.
- [ ] **[D]** Before the push to main: `tools/ci.sh` green (`flutter analyze`, `flutter test`, coverage, lesson validation).

## 3. Signing (keep secrets out of git)

- [ ] **[O]** iOS: in Xcode sign in with the Apple ID, let Xcode manage the distribution certificate and provisioning profile for `com.chesspaws.app`; register the App ID.
- [ ] **[D]** Android: generate an **upload key** (keystore), wire it through `android/key.properties` (git-ignored).
- [ ] **[O]** Enroll in **Play App Signing** (Google keeps the app signing key; you keep the upload key).
- [ ] **[O]** **Back up the keystore and its passwords** in a safe place (password manager + offline copy). **Never commit it to git** — the repo was found public (2026-12-19). Losing the upload key means a reset request to Google.

## 4. Store forms

**App Store Connect**
- [ ] **[O]** Create the app record: name, primary language, bundle id, SKU.
- [ ] **[O+D]** **App Privacy:** "**Data Not Collected**" (true for v1; see privacy draft).
- [ ] **[O]** Category **Kids**, one age band: **recommended 6–8** ("5 and under" would hide it from the main audience); say "ages 3–10" in the description.
- [ ] **[O+D]** Age rating questionnaire (2025 version): no violence, no user content, no web access, no purchases; age assurance / parental-controls questions → none. Expected rating **4+**.
- [ ] **[O]** Privacy policy URL, support URL, copyright, contact for App Review.
- [ ] **[O+D]** App Review note (draft in `docs/store/README.md`): how the parental gate works and how to pass it; v1 has **no external links and no purchases**.

**Google Play Console**
- [ ] **[O+D]** **Target audience and content:** ages **5 & under, 6–8, 9–12** → all under 13, so the **Families policy applies in full**; accept the declaration. Any SDK must be Families-certified (v1 has none that collect data).
- [ ] **[O+D]** **Data safety:** no data collected, no data shared (correct: data stays on the device); no ads (Ads declaration: "No"). Fill in only after the manifest check in §2.
- [ ] **[O+D]** **Content rating (IARC)** questionnaire.
- [ ] **[O]** App access (all content available, parental gate explained), privacy policy URL, contact email, category (Education or Puzzle/Board).
- [ ] **[O]** If shipped in the **UK**: the Age Appropriate Design Code applies; the design (offline, no data, no nudges) already meets it in spirit.

## 5. Store listing (az / ru / en)

- [x] **[D]** Listing texts in az, ru, en (`docs/store/listing/`; the App Store takes no az): app name (≤ 30 chars), Apple subtitle (≤ 30), Play short description (≤ 80), full description, Apple keywords (≤ 100 chars); no claims like "#1", no pressure.
- [ ] **[O]** Native-speaker check of the az listing.
- [x] **[D]** Screenshots and banner (`tools/store_screenshots/make.sh`; draw again for the final build, sizes in `docs/store/README.md`): iPhone 6.9″ (and 6.5″ if asked), iPad 13″ (app supports tablets), Android phone + 7″/10″ tablet; feature graphic 1024×500 for Play. Per language if possible. No child data, no real names.
- [ ] **[O]** Optional: app preview video (Apple) / promo video (Play).

## 6. Content and language readiness

- [ ] **[O]** **Voice recordings:** none exist yet; the app falls back to the device voice (or pictures if none). Choose services/actor using `docs/l10n/VOICE_SAMPLE.md` (D-029: az by a human actor, ru/en TTS with a commercial licence for a kids' app). Decide: ship v1 with recordings, or with device voice.
- [ ] **[D]** When files arrive: put them under `assets/audio/{az,ru,en}/{key}.m4a`, run `tools/voice_lines.dart` to list what is missing.
- [ ] **[O]** **Native Azerbaijani speaker review:** `docs/l10n/GLOSSARY.md` items 24–38 and the lines `uhu.daily.hint.side_hop_j`, `uhu.daily.intro.side_hop_j`, `uhu.sticker.fox.hint`.
- [ ] **[D]** Final `security-privacy-reviewer`, `code-reviewer`, `qa-engineer` passes on the release branch.

## 7. Testing on real phones

- [ ] **[O]** Have at least one iPhone and one Android phone (ideally one old/small Android); add testers.
- [ ] **[D]** TestFlight build (internal testers) and Play **internal testing** track; then the **closed test (12 testers × 14 days)** for a new personal Play account — **[O]** recruits the testers.
- [ ] **[O+D]** Real-device checks (from `docs/HANDOFF.md` "Still open"):
  - VoiceOver (iOS) and TalkBack (Android), including the bedtime screen and the parent zone
  - Voice and sound, haptics; device voice fallback in az/ru/en; no-voice → picture hint
  - Map scrolling on an old device
  - Kill the app right after choosing a costume (choice kept)
  - App-switcher cover hides the parent zone / nickname
  - Nickname entry with az and ru keyboards
  - Small phones (320 pt wide): 8×8 board in the 3–5 mode, tap and drag
  - Backup/restore or phone-to-phone transfer keeps progress (Android 12+ and iOS)
  - Delete all data returns to the first launch

## 8. Submit

- [ ] **[O]** Submit for App Review; publish the Play release to production after the closed test.
- [ ] **[O+D]** Answer reviewer questions (usually about the parental gate and Kids/Families rules).
- [ ] **[D]** After release: tag `v1.0.0` in git, bump the build number for every new upload.
