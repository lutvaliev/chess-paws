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

## 3. Board and game words

| Concept | en | ru | az | Notes |
|---|---|---|---|---|
| Board | board | доска | taxta (şahmat taxtası) | |
| Square | square | клетка | xana | az locative/dative: e4 xanasında / e4 xanasına |
| File ("street") | street | улица | küçə | Vertical line a–h. Kids' metaphor, lessons only |
| Rank ("path") | path | тропинка | cığır | Horizontal line 1–8. Also used for "lost path" (404) |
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
