# Chess Paws — Online Roadmap

Version 1.0 is fully offline (no server, no accounts, no network permission in the Android release manifest). This note describes how online features could be added later **without breaking the kids'-app rules** (CLAUDE.md §3, PROJECT_BRIEF "Безопасность"). Nothing here is built yet; Stages 8 and 9 are postponed (D-028).

## Principles for every online feature

1. **The grown-up turns it on.** Every online entry point (buy, sign in, invite a friend) sits behind the parental gate. The current gate ("a number in words") is fine only for settings and in-app pages; before any external link, `mailto:` or purchase the gate needs a harder task (e.g. a multiplication or putting digits in order), because a reading child can solve the current one (D-027).
2. **The child never types to another person.** No free-text chat, no usernames chosen by the child, no profile pictures, no voice. Only pre-set emoji reactions (PROJECT_BRIEF).
3. **Data minimization.** The server stores only what the feature needs. The child's nickname stays on the device (D-027) and is never uploaded. No birth date, no location, no device or advertising IDs.
4. **No third-party analytics, ads or tracking SDKs**, ever. Crash reporting is first-party only (App Store Connect crashes, Play Console vitals); third-party crash SDKs are effectively barred in the Kids Category.
5. **Offline stays complete.** Online features add convenience; nothing a child already has is locked behind the network.
6. **Policy first.** Privacy policy and store forms are updated and reviewed *before* the release that adds the feature (see table below).

## Stage 8 — Subscription

- **What:** monthly/yearly subscription with a trial (PROJECT_BRIEF §4). The child only sees a padlock and Uhu says "ask a grown-up"; the paywall opens behind the gate.
- **How:** StoreKit / Google Play Billing through `in_app_purchase` only (first-party, no extra data processor). RevenueCat only as a last resort: Apple guidelines 1.3 and 5.1.4 bar Kids apps from sending device data to third parties. All access goes through `EntitlementService`; set `kUnlockAll = false`.
- **Data:** none of ours. Apple/Google handle payment; the app only reads the entitlement status on the device. Receipt validation, if any, without user identifiers.
- **No dark patterns:** no countdowns, no "last chance", clear price and renewal terms, a working "Restore purchases", cancellation explained.

## Stage 9 — Optional cloud sync (Supabase, D-002)

- **What:** a parent signs in to keep progress across devices.
- **Who signs in:** the **parent**, with Sign in with Apple / Google or email magic link, behind the gate. Children never have accounts.
- **What is uploaded:** progress rows only (already keyed by `profileId` with `updatedAt`, D-001): lesson results, daily quests, seen rewards, costume/board theme, age mode, animal, screen-time settings. **Not** the nickname, not saved-game details unless needed.
- **Server:** Supabase in an EU region, Row Level Security so a parent can read only their own rows, encrypted at rest, a DPA signed. No server-side analytics.
- **Parent rights:** view, export and delete the cloud data from the parent zone; "Delete all data" also deletes the cloud copy and the account. Inactive accounts are removed after a stated period.
- **Network hygiene:** HTTPS only, certificate validation, no third-party web views, every external link behind the gate.

## Later — Online play with friends (not planned yet)

- **Matching only with friends** by an **invite code created by a parent** and given to another parent outside the app. Codes are high-entropy, single-use and expire quickly; **both parents approve** the link. No public lobby, no random opponents, no friend search.
- **Identity in a game:** the chosen forest animal only. No names, no nicknames.
- **Communication:** a fixed set of emoji reactions (e.g. 👍 😀 🤔 🎉). No text, no voice, no images.
- **Moderation:** with no free content, moderation is limited to blocking: a parent can remove a friend link at any time; abusive patterns (spamming invites) are rate-limited server-side.
- **Technology:** `RemoteOpponent` behind the existing `GameSession` / `Opponent` abstraction; moves are already UCI and games are rebuilt from the move list, so the game screen does not change. Realtime via Supabase Realtime (same backend as Stage 9).
- **Consent:** verifiable parental consent under COPPA before linking friends, because two families' children are connected; GDPR-K consent age per EU country.

## What changes in the policy and store forms

| Feature | Privacy policy | Apple App Privacy | Google Data safety | Other |
|---|---|---|---|---|
| Subscription | Purchases via Apple/Google; RevenueCat named if used | Purchase history only if we receive it | "Purchase history" if collected | Kids: purchases behind gate; Families: Play Billing only |
| Cloud sync | Parent account (email or Apple/Google ID), progress data, region, retention, deletion | "Contact info: Email", "Identifiers: User ID", "Other user content"; linked to user, not tracking | "Personal info: Email", "App activity"; encrypted in transit, deletion available | Account deletion inside the app (Apple 5.1.1(v)); Sign in with Apple mandatory if Google sign-in is offered (4.8); add INTERNET permission |
| Online play | Invite codes, game moves, emoji reactions, friend links | "Gameplay content" / "Other" | "App activity" | COPPA verifiable parental consent; review Families "social features" rules |

Each step also needs a `security-privacy-reviewer` pass and a new decision entry in `docs/DECISIONS.md`.
