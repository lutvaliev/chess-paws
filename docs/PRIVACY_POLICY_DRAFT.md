# Chess Paws — Privacy Policy (DRAFT)

> Draft for the App Store, Google Play and parents. Replace the placeholders, have it read by someone who knows the law where you publish, then host it at a public URL (see `docs/RELEASE_CHECKLIST.md`). Every statement below was checked against the code on 2026-12-21; those on the open screen, the list of recent apps and the nickname behind the gate on 2026-12-22. If the app changes, update this page first.

**Developer:** [DEVELOPER NAME] · **Contact:** [CONTACT EMAIL] · **Effective date:** [EFFECTIVE DATE]

**Where to find this policy:** in the app, on a page in the Parent zone (behind the parental gate), in Azerbaijani, Russian and English; the in-app text is also published at [PRIVACY POLICY URL] (`docs/store/privacy/index.html`). This longer draft is for the legal check; neither may contradict the other.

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
- **Choices:** the costume and board theme the child picked, and whether games show animals or classic chess pieces.
- **Settings:** sound effects on/off, voice on/off, subtitles on/off, letters and numbers on the board on/off, and the optional daily screen-time limit.
- **Screen time:** seconds of play per calendar day, for at most the 7 most recent days with play, plus extra minutes a grown-up allowed on a day. Older days are deleted automatically.
- **Unfinished games:** at most one unfinished game against each computer opponent, stored as the list of moves, so the child can continue later.
- A few **first-launch flags** (for example, whether the welcome was shown).

We do not store a birth date, a real name, a photo, a voice recording, a location or any device identifier. This data never leaves the device through the app; we have no server.

**The open screen:** when you leave the app, the device's system (Android, iOS) may also remember which screen was open, to bring your child back to it. This record holds no personal data, and the app never returns to the Parent zone this way.

**The list of recent apps:** on Android 12 and earlier it may show a picture of the app's last screen, which can include the Parent zone or the nickname. The device makes this picture; we never receive it. On Android 13 and newer, and on iPhone and iPad, the app hides it.

## Voice

Uhu the owl speaks using **pre-recorded audio files** built into the app. Where a recording is missing, the app uses the device's text-to-speech:

- **Android:** the speech engine is part of your device (it may come from Google or from the phone's manufacturer). The app picks only voices that work without a network connection and asks for on-device speech; if there is none, Uhu stays silent and a picture hint is shown.
- **iPhone / iPad:** the speech voices installed on the device.

The speech engine receives only Uhu's fixed lines, never the child's nickname.

## Backups

Your device's own backup may include the app's data (and so the nickname):

- **iPhone / iPad:** the normal iCloud or computer backup of your device, controlled by you in the device settings. It includes the app's data (the database) except temporary files and caches.
- **Android 12 and newer:** only the database, and only to an end-to-end encrypted cloud backup or by direct phone-to-phone transfer.
- **Android 9–11:** only the database, and only when the backup is encrypted with your device secret, or by direct phone-to-phone transfer.
- **Android 8.1 and older:** no backup at all.

These backups belong to your Apple or Google account; we cannot see them.

## Deleting data

In the **Parent zone** (behind the parental gate) choose **Delete all data** and confirm. Every table is cleared at once and the app returns to its first launch. Uninstalling the app also removes all its data from the device (copies in your own device backups are managed in your device settings).

## Children's privacy (COPPA, GDPR-K)

Chess Paws is made for children. We do not knowingly collect personal information from anyone, child or adult, so no parental consent for data collection is needed. Settings, entering or changing the nickname, the screen-time limit and data deletion are only reachable behind a parental gate. The app is designed to follow the Apple App Store Kids Category and Google Play Families policies, the US Children's Online Privacy Protection Act (COPPA) and the GDPR rules for children (GDPR-K).

**GDPR:** the controller is [DEVELOPER NAME] ([CONTACT EMAIL]). The developer processes no personal data: everything stays on your device, so no legal basis for processing by the developer is needed, and there is nothing on our side to access, correct, export or delete. You have the right to complain to your data protection supervisory authority.

## Future changes

Later versions may add an optional **subscription** (bought by a grown-up through the App Store or Google Play, behind the parental gate) and an optional **cloud sign-in for parents** to keep progress across devices. Neither exists in this version. Before any such feature is released we will update this policy, say exactly what data is involved, update the store privacy forms, and **ask for a parent's verifiable consent before any new data is collected**. The effective date above will change with every update.

## Contact

Questions about privacy: [CONTACT EMAIL] · [DEVELOPER NAME], [POSTAL ADDRESS, if required]

---

### Open questions for the owner

1. **Placeholders:** developer name (person or company), contact email, effective date, privacy policy URL, and whether a postal address is needed (EU/DSA trader status, some app stores).
2. **iOS speech:** the code uses `AVSpeechSynthesizer` with the device's installed voices. Apple documents this as on-device, but the app does not check it per voice the way the Android code does.
3. **Android release build:** done. The merged release manifest was checked on 2026-12-21 (`docs/HANDOFF.md`): no INTERNET permission, no advertising ID. Check it again whenever a plugin is added or updated.
4. **Purchases:** "no purchases in this version" holds only while `kUnlockAll = true` (`lib/core/config/flags.dart`) and no purchase code ships (Stage 8 postponed, D-028).
5. **In-app policy page:** built (parent zone, behind the gate). It is a shorter version of this text; the public page must not contradict it.
6. **Legal review:** this draft is not legal advice; a short check by a lawyer familiar with COPPA/GDPR is recommended before launch.
