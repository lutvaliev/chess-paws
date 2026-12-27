# Store materials

| What | Where | Goes to |
|---|---|---|
| Texts | `listing/en.md`, `listing/ru.md` | App Store and Google Play |
| | `listing/az.md` | Google Play only: the App Store has no Azerbaijani listing |
| Screenshots | `tools/store_screenshots/make.sh` writes `build/store/{size}/{lang}/` | see below |
| Banner | the same script: `build/store/play_feature_1024x500.png` | Google Play, "Feature graphic" |
| Icon | `play_icon_512.png` | Google Play (Apple takes it from the build) |
| Privacy page | `privacy/index.html`, written by `dart run tools/privacy_page.dart` | any public web address |

Text lengths are checked by `test/tools/store_listing_test.dart`, the privacy page by `test/tools/privacy_page_test.dart`.

## Screenshots

Real app screens under a short caption; no child's data. Draw them again after every visible change of the app.

| Folder | Size | Where |
|---|---|---|
| `appstore_iphone_6.9` | 1320 × 2868 | App Store, iPhone 6.9″ (smaller iPhones use the same) |
| `appstore_ipad_13` | 2064 × 2752 | App Store, iPad 13″ (required, the app runs on iPad) |
| `play_phone` | 1080 × 1920 | Google Play, phone |
| `play_tablet` | 1440 × 2560 | Google Play, 7″ and 10″ tablets |

Sizes checked on 2026-12-22 against [Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) and [Google](https://support.google.com/googleplay/android-developer/answer/9866151); look again before uploading.

## Before publishing

1. Fill in the developer name, contact address and date in `lib/core/config/flags.dart`; run `dart run tools/privacy_page.dart` and `dart run tools/release_check.dart`.
2. A native speaker reads `listing/az.md`. The voice recordings are in the app, or the lines about Uhu's voice (all three listings, the App Review note) are changed: a phone without a voice for the language stays silent.
3. The texts promise what version 1 has. If purchases, links or an online feature arrive, change "No ads and no purchases", "no links to websites" and "Works without the internet" first.

## Note for App Review (English, paste into "Notes")

```
Chess Paws teaches chess to children aged 3–10. It works fully offline: there is no account, no server, no ads, no analytics, no in-app purchase and no external link.

Parental gate: tap the button with the grown-up and child at the top of the map. Hold the round button for 3 seconds, then type the number that is written in words (for example "fifty-two" = 52). After three wrong numbers the gate rests for 30 seconds. Behind it are the child's progress, profile, settings (language, sound, board), the daily time limit, the privacy page and data deletion.

On first launch choose a language and an age mode. Ages 3–5 shows no text: every instruction is spoken, and the ear button repeats it; without a voice on the device a picture hint is shown instead. Ages 6–10 shows short texts.

Nothing is behind a payment. Lessons and mini-game levels open one after another as the previous one is finished; games against the forest friends are open from the start.
```
