# Chess Paws — Forest glossary (en / ru / az)

Owner: localization-specialist. Every new string, lesson and voice line must use these terms.
If a term changes, update this file first, then all three ARB files and `assets/content/voice_lines.json`.

Conventions
- Animal and team names are treated as **names** inside the game and are capitalized in all three
  languages ("Sun Fox", "Солнечная Лиса", "Günəş Tülküsü").
- Square coordinates (`e4`) are never translated: international letters a–h, digits 1–8.
- Child-facing copy addresses the child informally: you / ты / sən.
- Uhu is a **he** in ru ("совёнок Уху сказал") and has no grammatical gender in az/en ("Uhu").

## 1. Characters and teams

| Concept | en | ru | az | Notes |
|---|---|---|---|---|
| Guide owl | Uhu (the owl) | Уху (совёнок) | Uhu (bayquş balası) | Name never translated. az inflects with buffer: Uhuyam, Uhunun, Uhuya |
| White side | Sun / Sun team | Солнечная команда; adj. Солнечный/-ая | Günəş komandası; noun-attribute Günəş | Moves first |
| Black side | Moon / Moon team | Лунная команда; adj. Лунный/-ая | Ay komandası; noun-attribute Ay | Moves second |
| Whose turn | Sun's turn | Ходит Солнечная команда | Günəş komandasının növbəsi | |

### Computer opponents (6–10)

| Strength | en | ru | az | Notes |
|---|---|---|---|---|
| 1 | Hedgehog | Ёжик | Kirpi | |
| 2 | Badger | Барсук | Porsuq | |
| 3 | Wolf | Волк | Canavar | Native reviewer: "Canavar" or "Qurd"? |
| 4 | Bear | Медведь | Ayı | Do not confuse with the Ay (Moon) team |

## 2. Pieces (animals)

| Chess | en | ru (nom / acc / instr) | gender ru | az (base / with team / acc / dat) |
|---|---|---|---|---|
| King | Lion | Лев / Льва / Львом | m | Şir / Günəş Şiri / Şiri / Şirə |
| Queen | Fox | Лиса / Лису / Лисой | f | Tülkü / Günəş Tülküsü / Tülkünü / Tülküyə |
| Rook | Beaver | Бобёр / Бобра / Бобром | m | Qunduz / Günəş Qunduzu / Qunduzu / Qunduza |
| Bishop | Little elephant | Слонёнок / Слонёнка / Слонёнком | m | Fil balası / Günəş Fil balası / Fil balasını / Fil balasına |
| Knight | Pony | Пони (indeclinable) | m (agree as masc.: Солнечный Пони) | Poni / Günəş Ponisi / Ponini / Poniyə |
| Pawn | Bunny | Зайчонок / Зайчонка / Зайчонком | m | Dovşancıq / Günəş Dovşancığı / Dovşancığı / Dovşancığa |

Russian agreement: Солнечный/Лунный + Лев, Бобёр, Слонёнок, Пони, Зайчонок; Солнечная/Лунная + Лиса.
Azerbaijani: team + animal is an izafet ("Günəş Şiri" = the Sun's Lion). "Fil balası" already carries
the possessive suffix, so it stays "Günəş Fil balası" (no double suffix).

## 2a. Real chess pieces (chapter `classic` and the switch in games, D-036)

Ordinary words, so lowercase inside a sentence; the team stays capitalized in screen-reader text
("Солнечная ладья") and lowercase in voice lines ("солнечных коней"). Used only while the board shows real pieces.

| Animal | en | ru (nom / acc / instr) | gender ru | az (base / with team / acc / dat) |
|---|---|---|---|---|
| Lion | king | король / короля / королём | m | şah / Günəş şahı / şahı / şaha |
| Fox | queen | ферзь / ферзя / ферзём | m | vəzir / Günəş vəziri / vəziri / vəzirə |
| Beaver | rook | ладья / ладью / ладьёй | f | top / Günəş topu / topu / topa |
| Little elephant | bishop | слон / слона / слоном | m | fil / Günəş fili / fili / filə |
| Pony | knight | конь / коня / конём | m | at / Günəş atı / atı / ata |
| Bunny | pawn | пешка / пешку / пешкой | f | piyada / Günəş piyadası / piyadanı / piyadaya |

The cross on the king is a "little plus" (плюсик, üstəgəl): a word for the shape only.

## 3. Board and game words

| Concept | en | ru | az | Notes |
|---|---|---|---|---|
| Board | board | доска | taxta (şahmat taxtası) | |
| Square | square | клетка | xana | az locative/dative: e4 xanasında / e4 xanasına |
| File ("street") | street | улица | küçə | Vertical line a–h. Kids' metaphor, lessons only |
| Rank ("path") | path | тропинка | cığır | Horizontal line 1–8. Also used for "lost path" (404) |
| Board labels a–h, 1–8 | letters and numbers | буквы и цифры | hərflər və rəqəmlər | Settings switch (D-037). Never "coordinates" for families |
| Piece value | carrots | морковки | yerkökü | "The Fox is worth 9 carrots". Use ICU plural, see §5 |
| Move (noun) | move | ход | gediş | |
| Move (verb, child) | go / move | идти / пойти | getmək | "Bura get" = Move here |
| Capture | take | брать / взять | götürmək | Friendly: captured animal "hops off to rest" (отдыхать / dincəlmək) |
| Castling | castle / castling | рокировка, делать рокировку | qalaqurma, qalaqurma etmək | Real chess term kept for 6–10 |
| Promotion | Bunny becomes … | Зайчонок становится … | Dovşancıq … çevrilir | Magic transformation |
| Check | the Lion is in check / in danger | Лев под шахом / Льву грозит опасность | Şir şah altındadır / Şir təhlükədədir | Voice lines prefer the soft "in danger" wording |
| Checkmate | checkmate — the Lion can't escape | мат — Льву некуда спрятаться | mat — Şirin qaçmağa yeri yoxdur | Celebrate the winner; never "you lost" |
| Stalemate | stalemate — nobody can move, it's a draw | пат — ходить некуда, ничья | pat — gediş yoxdur, heç-heçə | |
| Draw | draw | ничья | heç-heçə | |
| Win | team wins | команда победила | komandası qalib gəldi | |
| Hint glow | try here | попробуй здесь | buranı sına | |
| Try again | try another square | попробуй другую клетку | başqa xananı sına | Never "wrong" / "ошибка" / "səhv" in child copy |
| Playground | Playground | Игровая площадка | Oyun meydançası | Temporary board sandbox |
| Listen again | Listen again | Послушать ещё раз | Yenidən dinlə | Ear button |
| Home | Home | Домой | Evə | |

## 3a. Voice-line words (Uhu's scripts, `assets/content/voice_lines.json`)

| Concept | en | ru | az | Notes |
|---|---|---|---|---|
| Piece (generic, cute) | animal(s) | зверёк / зверята; лунные зверята | heyvan; Ay heyvanları | "Moon animals" = лунные зверята / Ay heyvanları (lowercase in ru when not one named animal) |
| Tap (instruction) | tap | нажми (на …) | toxun (…-a/ə) | One verb everywhere |
| Pick up a carrot | collect / pick up | собрать / подобрать | yığmaq | Never the capture verb (брать / götürmək) for carrots |
| Pawn step | hop | прыг! / прыгать | hop! / hoppanmaq | "Hop, hop!" = Прыг-прыг! / Hop, hop! |
| Pawn double step | big jump | большой прыжок | böyük sıçrayış | Junior |
| Pawn capture (toddler) | side hop | прыжок вбок | yana hoppanma; "Yana hop!" | Toddler wording for the diagonal capture |
| Diagonally | diagonally | по диагонали | çəpinə | Junior only |
| Jump over (blocked) | jump over | перепрыгнуть (через) | üstündən atlamaq | |
| Hops off to rest (captured) | hops off to rest | уходит отдыхать | dincəlməyə gedir | |
| Flag (goal marker) | flag | флажок | bayraq | |
| Sparkling (hint glow) | sparkling square | сверкающая клетка | parlayan xana | |
| Starting path (rank 2) | starting path | стартовая тропинка | başlanğıc cığırı | |
| Light / dark square | light / dark | светлая / тёмная | açıq / tünd | "like sunshine / like grass" = как солнышко / как травка; günəş kimi / ot kimi |
| Corner / edge | corner / edge | угол / край | künc / kənar | |
| Map: lesson | stone (bouncing stone) | камешек (прыгающий камешек) | daş (hoppanan daş) | map.md: lesson = stepping stone |
| Map: chapter | glade | полянка | tala | Sleeping glade: полянка спит / tala yatır |
| Grown-up | grown-up | взрослый | böyüklər / böyük biri | Parental gate wording, never "parent pays" |
| Owl call | Hoo-hoo! | Ух-ух! | Hu-hu! | A sound, not a word; Uhu's signature |
| Oops | Oops! | Ой! | Ups! | Never "Ay!" in az (see §4) |
| Reward buttons | arrow / little house | стрелка / домик | ox / evcik | Next lesson / back to map |

Numbers in voice lines: **counts** are written as words ("eight rows", "sixty-four squares",
"четыре морковки", "dörd yerkökü"). **Board labels** stay as symbols, like square names: "path 4" =
"тропинка 4" = "4 nömrəli cığır", "street c" = "улица c" = "c küçəsi". Toddler lines never contain
digits or square names (test: `test/l10n/voice_lines_test.dart`).

Russian, gender-neutral child: Uhu never uses past-tense verbs or adjectives about the child
("ты нашёл", "готов", "ты настоящий …"). Use present/future, impersonal forms or "Молодец!"
("Получилось!", "Эта клетка уже найдена!", "Начинаем?").

## 3b. Rewards and the daily quest (Stage 6)

| Concept | en | ru | az | Notes |
|---|---|---|---|---|
| Sticker | sticker | наклейка | stiker * | Found or earned, never bought |
| Album | album | альбом | albom | |
| Costume | costume; clothes | наряд | geyim * | Hats and scarves of the Sun animals. Wardrobe tab = Наряды / Geyimlər |
| Board theme | board | доска | taxta | To the child it is "a new board"; the word "theme" is not used |
| Daily quest | today's quest | задание на сегодня; лесное задание | bugünkü tapşırıq; meşə tapşırığı * | Never "квест". No tomorrow, missed days or days in a row |
| Leaf (sticker) | … leaf; golden leaf | листик …; золотой листик | … yarpağı; qızıl yarpaq | |
| Star (reward) | star | звёздочка | ulduz | Screen reader labels say "звезда" |
| Surprise | surprise | сюрприз | sürpriz | Several new rewards at once |
| Not found yet | not found yet | ещё не найдено | hələ tapılmayıb | Never "locked" or "missed" |
| Forest rivals | Forest rivals | Лесные соперники | Meşə rəqibləri | Album group: computer opponents |
| Slanted line (diagonal, toddler) | slanted line | косая линия | çəp xətt * | Junior lessons say "по диагонали" / "çəpinə" |
| Far edge | far edge | дальний край | uzaq kənar | Last rank |
| Blocking friend | stays put | стоит на месте | yerində durur | Not "resting": that means captured |

Costumes: Straw hat = Соломенная шляпа = Həsir şlyapa * · Wizard's hat = Шляпа волшебника = Sehrbaz papağı ·
Warm winter hat = Зимняя шапка = İsti qış papağı · Flower crown = Венок из цветов = Çiçək tacı * ·
Red scarf = Красный шарф = Qırmızı şərf.

Board themes: Sunny meadow = Солнечная полянка = Günəşli çəmən · Snowy forest = Снежный лес = Qarlı meşə ·
Green swamp = Зелёное болото = Yaşıl bataqlıq.

Plants (ru "листик" + genitive, az + "yarpağı"): birch = берёза = tozağacı · oak = дуб = palıd ·
maple = клён = ağcaqayın · clover = клевер = yonca · willow = ива = söyüd · aspen = осина = titrək qovaq * ·
rowan = рябина = quşarmudu * · fern = папоротник = qıjı * · linden = липа = cökə · water lily = кувшинка =
suzanbağı * · chestnut = каштан = şabalıd · ginkgo = гинкго = ginkqo *.

\* For a native speaker to confirm, see §6.

## 3c. Parent zone and bedtime (Stage 7)

Grown-ups are addressed formally (вы / siz). Button labels are commands to the app: ru infinitive
("Добавить 15 минут"), az short imperative ("əlavə et"), as in "Davam et". Sentences and instructions to
the grown-up use "siz" ("cəhd edin").

| Concept | en | ru | az | Notes |
|---|---|---|---|---|
| Progress | Progress | Прогресс | İrəliləyiş | No grades, "weak", "behind" or "only" |
| Level | level | уровень | səviyyə | Grown-ups only: a lesson, a mini-game level or an opponent |
| Topic | topic | тема | mövzu | A chapter or a mini-game |
| Good to practice | good to practice | полезно повторить | təkrarlamaq faydalıdır * | |
| Age mode | age mode | возрастной режим | yaş rejimi | |
| Nickname | nickname | прозвище | ləqəb * | Shown, never spoken. Cannot be inflected: use it alone or as an address ("…, {name}!") |
| Play time | play time | время игры | oyun vaxtı | |
| Time limit | time limit | лимит времени | vaxt limiti | Grown-ups only. The child never hears or sees it |
| Lift for today (action / state) | turn off the limit today / no limit today | снять лимит на сегодня / сегодня без лимита | limiti bu gün söndür * / bu gün limit yoxdur | Take back: вернуть лимит на сегодня / limiti bu gün qaytar * |
| Short durations | 25 min; 1 h 5 min | 25 мин; 1 ч 5 мин | 25 dəq; 1 saat 5 dəq * | Not inflected. Zero for screen readers: no play time / без игры / oyunsuz * |
| Device backup | your own device backup | ваша резервная копия устройства | cihazınızın ehtiyat nüsxəsi | |
| Unfinished game | unfinished game | неоконченная партия | yarımçıq qalmış oyun | Stored on the device |
| Settings | settings | настройки | ayarlar | |
| Forest at bedtime | the forest is resting | лес отдыхает | meşə dincəlir | Only for the forest; an animal that "rests" was captured |
| Sleepy | the animals are sleepy | зверята хотят спать | heyvanların yuxusu gəlir | |
| See you soon | see you soon | до скорой встречи | tezliklə görüşərik * | |

Bedtime copy for the child never says: time is up, enough, no more, you must, night, tomorrow, "ask a grown-up for more"
(ru: время вышло, хватит, больше нельзя, пора; az: vaxt bitdi, bəsdir, daha olmaz).

## 4. Words to avoid

- "Ay!" as an interjection in az — collides with the Moon team name (Ay). Use "Vay!" / "Ups!".
- "yoxla" for "try" in az — it means "check/verify"; use "sına".
- "şah" in az child copy outside of *check*: in our world the king is Şir, so "şah" means only check.
- ru: "ошибка", "неправильно", "проиграл"; en: "wrong", "you lost"; az: "səhv", "uduzdun".
- "kill / eat / убить / съесть / öldürmək / yemək" for captures.

## 5. Plurals (ICU)

| Language | Categories | Example (carrots) |
|---|---|---|
| en | one, other | `{count, plural, =1{1 carrot} other{{count} carrots}}` |
| ru | one, few, many, other | `{count, plural, one{{count} морковка} few{{count} морковки} many{{count} морковок} other{{count} морковки}}` |
| az | one, other (noun stays singular after numbers) | `{count, plural, other{{count} yerkökü}}` |

## 6. For a native Azerbaijani reviewer — please double-check

1. **Dovşancıq** (bunny) for the pawn: is it natural and cute, or would "dovşan balası" sound better?
2. **Fil balası** (little elephant) for the bishop, and the izafet "Günəş Fil balası" without an extra suffix.
3. **Poni** and its forms Ponisi / Ponini / Poniyə.
4. **götürmək** for capture (alternatives: "vurmaq" is the chess term, "almaq").
5. **şah altındadır** for "in check" (alternative: "Şirə şah var").
6. **qalaqurma** for castling (alternative: "rokirovka").
7. **xana** for square and **küçə / cığır** for file / rank.
8. **sına** ("try") in "buranı sına" / "Başqa xananı sına".
9. **Oyun meydançası** for Playground; **Evə** as the Home button label (vs "Ev" / "Ana səhifə").
10. **yerkökü** plural behaviour with numbers ("9 yerkökü").
11. **toxun** for "tap" in instructions ("Ona toxun!", "Hoppanan daşa toxun!") vs "bas".
12. **hoppanmaq / Hop!** for the Bunny's hop, **sıçrayış** for the big jump, **yana hoppanma** for the
    toddler "side hop" capture.
13. **çəpinə** for "diagonally" (junior).
14. **tala** for glade/clearing, **daş** for the map stone, **evcik** for the little-house button.
15. **Hu-hu!** as the owl call and **Ups!** for "Oops".
16. **N nömrəli cığır** for "path N" and **c küçəsi** for "street c" (how should TTS say the letter c?).
17. **böyüklər** ("Bu talanı böyüklər açır") for "a grown-up".
18. **usta** for the Beaver "builder" and the toddler metaphor "dümdüz gedir, sanki körpü üstündə"
    (en: "like along a log").
19. **Meşə cığırı dolaşıq düşdü** ("The forest path got tangled", content load error). Is
    "dolaşıq düşmək" natural here, or is "qarışdı" better? ("dolaşdı" alone reads as "wandered".)
20. **Tapşırıq {current}, cəmi {total}** for "Task 2 of 4" (screen reader). Chosen over "2 / 4"
    because TTS may read the slash. Alternative: "{total} tapşırıqdan {current}-i" (needs a
    number-dependent suffix, so it was avoided).
21. **{total} yerkökündən {count} yığıldı** ("2 of 3 carrots collected") and **Dərs bitdi!**
    ("Lesson complete!"; alternative "Dərs tamamlandı!").
22. **Yenə cəhd et** for the retry button (vs "Yenidən cəhd et" / "Bir də sına").
23. First launch and parent area (D-024): "Böyüklər üçün bir dəqiqə" (setup title), "Meşədə kim olacaqsan?",
    "Uşağın heyvanı", "Düyməni 3 saniyə basıb saxlayın", "Davam et" (Continue on the map). Parents are addressed as siz.

24. **stiker** for sticker (alternative: "yapışqan şəkil").
25. **geyim** for a costume made of one hat or scarf, and "Geyim olmadan" for "No costume".
26. **tapşırıq** for the daily quest: "Bugünkü meşə tapşırığı", "Günün tapşırığında tapılıb".
27. **çəp xətt** for the toddler "slanted line": would a child of 3–5 understand it?
28. **Çiçək tacı** (flower crown; "çələng" was avoided because it also means a funeral wreath) and **Həsir şlyapa**.
29. Plants: **titrək qovaq** (aspen), **quşarmudu** (rowan), **qıjı** (fern), **suzanbağı** (water lily),
    **ginkqo** (spelling), and **qoza** for "acorn" ("Palıd ağacında qozalar bitir").
30. **Porsuqla / Ayı ilə oyunda qalib gəl** for "win a game with …".
31. **Kirpi yumrulanıb tikanlı topa çevrilə bilir** ("curls up into a prickly ball") and **ulayır** (wolves "sing").
32. **ləqəb** for nickname: neutral, or does it sound like a teasing name? Alternative: "əzizləmə adı".
    Also "(istəyə görə)" for "(optional)".
33. **Limiti bu gün söndür / qaytar** for "turn off the limit today / turn it back on" and **Limit dolanda**
    ("when the limit is reached").
34. **dəq** as the short form of "dəqiqə" (without a period), and **oyunsuz** for "no play time"
    ("Bazar ertəsi, oyunsuz").
35. **Təkrarlamaq faydalıdır** for "Good to practice": calm, not a judgement?
36. **Tezliklə görüşərik!** for "See you soon!" and **Heyvanların yuxusu gəlir** for "The animals are sleepy".
37. **yarımçıq qalmış oyunlar** (unfinished games), **ehtiyat nüsxəsi** (backup), **izləmə** (tracking),
    **ayarlar** (settings; alternative "parametrlər").
38. **Uhu heyvanları yatızdırır** for "Uhu puts the animals to sleep" (alternative "yatırır"), and
    **Həmişə açıqdır** / **sönülü olanda** for a voice that is on / off.
39. Privacy page (parents, Stage 11): **Məxfilik** for "Privacy" (title and data-screen row) and
    **Uşaqların məxfiliyi** for "Children's privacy".
40. **nitq mühərriki** for the device's "speech engine" (alternatives: "nitq sintezatoru", "mətni səsləndirmə").
41. **məkan** for location in the permissions list (as in iOS "Məkan xidmətləri"), and **cihaz identifikatoru**,
    **reklam identifikatoru**, **verilənlər bazası** (database).
42. **istəyə görə abunəlik** for "optional subscription" and **valideyndən razılıq** for "a parent's consent".
43. **bilərəkdən şəxsi məlumat toplamırıq** for "we do not knowingly collect personal information".
44. **Məlumatların qorunması üzrə səlahiyyətli orqan** for "your data protection authority", and
    **Bu səhifə {date} tarixindən qüvvədədir** for "This page is in effect from {date}".
45. **hansı ekranın açıq olduğunu yadda saxlaya bilər** for "may remember which screen was open", and
    **son tətbiqlər siyahısı** for "the list of recent apps" (privacy page).
46. Mate puzzles: **cığırı qoruyur** ("guards a path"), **Şirinin yeri dardır** ("the Lion is squeezed in"),
    **küncdən çıxarmaq** ("to lure out of the corner") and **iki gedişə qalib gəl** ("win in two moves").
47. Real chess (chapter 14): **üstəgəl** for the plus-shaped cross on the king, **kürəciklər** for the balls on the
    queen's crown, **sivri papaq** for the bishop's hat, **Fil eynilə Fil balası kimi gedir** ("the bishop
    moves just like the Little elephant"), **Ay şahı şah altındadır** ("the Moon king is in check"), and
    **Günəş üçün oynayırsan** ("you play for the Sun").
48. Settings, the board switch (`settingsBoard`, `settingsCoordinates`, `settingsCoordinatesHelp`): do **hərflər və
    rəqəmlər** and the help line read naturally to a parent?

## 7. Screen reader / UI notes (Stage 3)

- "Chapter" in en screen-reader labels is "Полянка" / "Tala" in ru/az (the glade metaphor from §3a).
  The en copy keeps "Chapter" on purpose; consider "Glade" in en later for full consistency.
- Developer-menu strings (`debug*`) are never shown to children and do not follow the child-copy
  rules, but they stay translated because every key must exist in all three languages.
