# Chess Paws — Privacy Policy (DRAFT)

> Draft for the App Store, Google Play and parents. Replace the placeholders, have it read by someone who knows the law where you publish, then host it at a public URL (see `docs/RELEASE_CHECKLIST.md`). Every statement below was checked against the code on branch `stage-11-polish` (2026-12-21). If the app changes, update this page first.

**Developer:** [DEVELOPER NAME] · **Contact:** [CONTACT EMAIL] · **Effective date:** [EFFECTIVE DATE]

## In short

Chess Paws is a chess app for children aged 3–10. It works fully offline. **We do not collect, receive or share any data about your child or you.** Everything the app remembers stays on your device.

- No accounts, no sign-in.
- No ads.
- No analytics, no tracking, no third-party SDKs that collect data.
- No advertising identifier. On Android the advertising ID permission is removed from the app.
- No permissions are asked (no camera, microphone, location, contacts, photos or notifications).
- No purchases in this version: all content is free.
- No chat and no contact between players.

## What the app stores on your device

The app keeps a small local database on the device (`chess_paws.sqlite`). It contains only:

- **Profile:** an optional nickname (entered by a grown-up behind the parental gate; shown on screen only, never spoken aloud), the chosen animal, the age mode (3–5 or 6–10) and the app language.
- **Progress:** completed lessons and mini-game levels with their best stars and the number of attempts, completed daily quests, and which stickers and rewards the child has already seen.
- **Choices:** the costume and board theme the child picked.
- **Settings:** sound effects on/off, voice on/off, subtitles on/off, and the optional daily screen-time limit.
- **Screen time:** seconds of play per calendar day, for at most the 7 most recent days with play, plus extra minutes a grown-up allowed on a day. Older days are deleted automatically.
- **Unfinished games:** at most one unfinished game against each computer opponent, stored as the list of moves, so the child can continue later.

We do not store a birth date, a real name, a photo, a voice recording, a location or any device identifier. This data never leaves the device through the app; we have no server.

## Voice

Uhu the owl speaks using **pre-recorded audio files** built into the app. Where a recording is missing, the app uses **the text-to-speech engine already installed on the device**:

- On Android the app only picks voices that work without a network connection and asks the engine for on-device synthesis; if no such voice exists, Uhu stays silent and the app shows a picture hint instead.
- On iOS the app uses Apple's built-in speech voices on the device.

Only Uhu's fixed lines are spoken. The child's nickname is never passed to the speech engine.

## Backups

Your device's own backup may include the app's database (and so the nickname):

- **iPhone / iPad:** the normal iCloud or computer backup of your device, controlled by you in the device settings.
- **Android 12 and newer:** cloud backup only when it is end-to-end encrypted, and direct phone-to-phone transfer.
- **Android 9–11:** backup only when it is encrypted with your device secret, or a direct phone-to-phone transfer.
- **Android 8.1 and older:** no backup at all.

Only the database is included; nothing else from the app. These backups belong to your Apple or Google account; we cannot see them.

## Deleting data

In the **Parent zone** (behind the parental gate) choose **Delete all data** and confirm. Every table is cleared at once and the app returns to its first launch. Uninstalling the app also removes all its data from the device (copies in your own device backups are managed in your device settings).

## Children's privacy (COPPA, GDPR-K)

Chess Paws is made for children. We do not knowingly collect personal information from anyone, child or adult, so no parental consent for data collection is needed. Settings, the nickname, the screen-time limit and data deletion are only reachable behind a parental gate. The app follows the Apple App Store Kids Category and Google Play Families policies, the US Children's Online Privacy Protection Act (COPPA) and the GDPR rules for children (GDPR-K). Because we hold no data, there is nothing for us to access, correct, export or delete on our side; all of it is on your device and in your control.

## Future changes

Later versions may add an optional **subscription** (bought by a grown-up through the App Store or Google Play, behind the parental gate) and an optional **cloud sign-in for parents** to keep progress across devices. Neither exists in this version. Before any such feature is released we will update this policy, say exactly what data is involved, and update the store privacy forms. The effective date above will change with every update.

## Contact

Questions about privacy: [CONTACT EMAIL] · [DEVELOPER NAME], [POSTAL ADDRESS, if required]

---

### Open questions for the owner

1. **Placeholders:** developer name (person or company), contact email, effective date, and whether a postal address is needed (EU/DSA trader status, some app stores).
2. **iOS speech:** the code uses `AVSpeechSynthesizer` with the device's installed voices. Apple documents this as on-device, but the app does not check it per voice the way the Android code does. The wording "on the device" relies on Apple's documentation, not on our code.
3. **Android release build has not been compiled yet** (no Android SDK on the build machine). The main manifest has no INTERNET permission (only the debug/profile manifests do, for Flutter tooling), but the *merged* release manifest must be checked after the first build to confirm that no plugin adds a network or other permission.
4. **Purchases:** "no purchases in this version" holds only while `kUnlockAll = true` (`lib/core/config/flags.dart`) and no purchase code ships (Stage 8 postponed, D-028).
5. **Privacy policy link inside the app:** not shown yet (D-027: "no addresses yet"). Apple expects it to be reachable in the app as well; it must go behind the parental gate once the URL exists.
6. **Legal review:** this draft is not legal advice; a short check by a lawyer familiar with COPPA/GDPR is recommended before launch.
