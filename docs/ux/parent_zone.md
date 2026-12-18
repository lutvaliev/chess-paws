# Parent area and bedtime (Stage 7, D-027)

## 1. Parent area (`/grown-ups`, after the gate)

One scrolling page, max width 460 pt, cream background. Each section is a white card (radius 20, 2 pt `cardEdge` border) with a 20 pt heading. Grown-ups read here: text in both age modes, formal address, tap targets ≥ 48 pt.

| Section | Content | Saved |
|---|---|---|
| Child | Name or nickname (text field, max 20 characters, "kept only on this device and its backup, never sent"), age chips 3–10, animal cards | at once (name as it is typed) |
| Progress | "Lessons completed: n of m" with one row per chapter, "Mini-game levels: n of m" with one row per game, "Worth practising together" list or "Nothing tricky so far." | — |
| Time in the app | Today, last 7 days total, seven bars (weekday letters; screen reader: date and minutes) | — |
| Daily limit | Hint ("Uhu gently puts the animals to sleep, no countdown"), cards: No limit / 15 / 30 / 45 / 60 min. When today's time is up: "Today's time is up." + "Add 15 minutes for today" | at once |
| Settings | Language cards, mode cards, switches: sound effects, music, Uhu's voice | at once |
| Data | Hint (what is removed), outlined red "Delete all data" → dialog "Delete everything?" / "This cannot be undone…" with Cancel and Delete | — |

Picking an age also picks the matching mode; tapping the picked age again removes it. If "Delete all data" fails, a snackbar says nothing was deleted and the button works again. Turning the voice off stops Uhu at once.

## 2. Bedtime (`/bedtime`)

Shown when the daily limit is used up. The one lesson, level or game under way at that moment may go on for up to 5 more minutes; anything else (another screen, a new lesson, system back) leads here. The page scrolls if large text does not fit.

- Background: vertical gradient #DCD6F0 → #F3EBCB (dusk to sand).
- Top right: the grown-ups' door (same icon and size as on the map).
- Center: Uhu (150 pt), dozing when not speaking, talking while `uhu.bedtime.goodnight` plays; tapping him repeats it.
- Below: three animals with drawn "z z z" (`ZzzPainter`), the child's animal in the middle and larger.
- 6–10 only: "The animals are sleepy. See you tomorrow!" or "Good night, {name}! See you tomorrow." (22 pt, w800). 3–5: no text.
- Nothing else: no clock, countdown, "come back in", progress or buttons for the child. Back does nothing.
