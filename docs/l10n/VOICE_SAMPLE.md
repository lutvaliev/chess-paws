# Пробник голоса Уху

20 реплик на каждом языке, чтобы сравнить сервисы озвучки до покупки. В них есть всё, что встречается в приложении: «Ух-ух!», похвала, подсказка шёпотом, вопрос, длинное объяснение, числа, шахматные термины и тихая реплика перед сном.

Всего около 1 100 символов на язык. Три языка в двух сервисах помещаются в бесплатные лимиты, даже с несколькими пробами разных голосов.

## Как Уху должен звучать (ASSET_PROMPTS §6.1)

Тёплый, добрый, немного смешной друг чуть старше ребёнка, а не строгий учитель. Говорит с улыбкой, медленно и понятно для трёхлетнего ребёнка, с паузами на запятых. Радуется искренне, подсказывает как будто делится секретом, «попробуй ещё» звучит легко. Не визгливо и не по-роботски.

## Где послушать бесплатно

**ElevenLabs** — elevenlabs.io → Text to Speech. Бесплатно 10 000 символов в месяц.
- Модель: **Eleven v3** или **Multilingual v2**, у них лучше всего с азербайджанским.
- Голос: в Voice Library найдите по словам `children`, `cartoon`, `storyteller`, `warm`. Попробуйте один голос на всех трёх языках: если везде звучит хорошо, Уху будет одинаковым персонажем.
- Stability около 40–50 %, Style немного выше нуля, чтобы голос был живым.

**Microsoft Azure** — speech.microsoft.com → Voice Gallery. Там можно вставить текст и послушать без настройки.
- az: `az-AZ-BanuNeural` (женский), `az-AZ-BabekNeural` (мужской)
- ru: `ru-RU-SvetlanaNeural`, `ru-RU-DariyaNeural`, `ru-RU-DmitryNeural`
- en: попробуйте `en-US-AnaNeural` (детский), `en-US-JennyNeural`, `en-GB-MaisieNeural` (детский)
- Голосу можно немного поднять Pitch (+5–10 %) и чуть замедлить Rate (−5–10 %).

Вставляйте блок одного языка целиком: реплики разделены пустой строкой, сервис сделает между ними паузы.

## На что обратить внимание

1. **Азербайджанский — главный вопрос.** Звучит ли как бакинский носитель, без турецкого или русского акцента? Правильные ли ударения и гармония гласных? Если можно, дайте послушать носителю.
2. **Ударения в русском**: «рокировка», «зверята», «лунного», слова с ё.
3. **«Ух-ух! / Hoo-hoo! / Hu-hu!»** — смешок, а не крик совы и не «ух» по буквам.
4. **Термины**: «пат», «взятие на проходе», «checkmate», «castling», «qalaqurma».
5. **Длинные реплики (16–18)**: не устаёт ли слушать, есть ли паузы.
6. **Последняя реплика**: может ли голос говорить тихо и мягко.

Оцените каждый сервис на каждом языке, например «az: ElevenLabs 4/5, Azure 3/5». От этого зависит, нужен ли живой диктор для az (решение D-029).


## Azərbaycanca — текст для вставки

```text
Hu-hu! Kim gəlib? Meşəyə buyur!

Salam, mən Uhuyam! Xoş gəldin! Hoppanan daşa toxun!

Ura! Bacardın!

Sən əsl meşə səyyahısan!

Az qaldı! Gəl bir də sınayaq.

Bax, o xana parıldayır! Oranı sına.

Xırt! Yerkökü!

Ups! Cığır dolaşıq düşdü. Dairəvi oxa toxun!

Kiminlə oynamaq istəyirsən?

Şşş, bu daş hələ yatır. Əvvəlcə hoppanan daşda oyna!

Vay! Şir təhlükədədir. Gəl ona kömək edək!

Qunduz dümdüz gedir, sanki körpü üstündə.

Bir az da ulduz yığ, bu geyim sənin olacaq!

Qunduz beş yerkökü dəyərindədir.

Bayraq cəmi iki xana yuxarıdadır, amma Poni düz getmir. İki tullanmada çata bilərsən?

Mat, xilas olmaq mümkün olmayan şahdır. Şirin çəkiləcəyi yer yoxdur, arada qoyacaq dost yoxdur, hücum edəni götürən də yoxdur.

Oyunda bir dəfə Şir və Qunduz birlikdə gedə bilər. Buna qalaqurma deyilir: Şir Qunduzun evində gizlənir.

Dovşancıq böyük tullanma ilə Günəş Dovşancığının yanından keçibsə, onu keçərkən götürmək olar, sanki bir xana hoppanıb.

Pat heç-heçədir: heç kim qalib gəlmir. Ona görə qalib gələndə ehtiyatlı ol!

Hu-hu! Heyvanlarımızın yuxusu gəlir. Şirin yuxular! Tezliklə görüşərik!
```

## Русский — текст для вставки

```text
Ух-ух! Кто это тут? Заходи в лес!

Привет, я Уху! Добро пожаловать! Нажми на прыгающий камешек!

Ура! Получилось!

Ты знаешь лес всё лучше и лучше!

Почти! Давай ещё разок.

Смотри, эта клетка сверкает! Попробуй туда.

Хрум! Морковка!

Ой! Тропинка запуталась. Нажми на круглую стрелку!

С кем хочешь сыграть?

Тсс, этот камешек ещё спит. Сначала поиграй на прыгающем!

Ой! Льву грозит опасность. Давай ему поможем!

Бобёр ходит прямо, как по брёвнышку.

Собери ещё звёздочек, и этот наряд будет твоим!

Бобёр стоит пять морковок.

Флажок всего в двух клетках, но Пони не ходит прямо. Доберёшься за два прыжка?

Мат, это шах, от которого не спастись. Льву некуда уйти, нечем закрыться и некому взять нападающего.

Один раз за партию Лев и Бобёр могут пойти вместе. Это называется рокировка: Лев прячется в домик Бобра.

Если Зайчонок большим прыжком проскочил мимо Солнечного Зайчонка, его можно взять на проходе, как будто он прыгнул на одну клетку.

Пат, это ничья: никто не выиграл. Поэтому, когда выигрываешь, будь осторожен!

Ух-ух! Наши зверята хотят спать. Сладких снов! До скорой встречи!
```

## English — текст для вставки

```text
Hoo-hoo! Who is here? Come into the forest!

Hi, I'm Uhu! Welcome! Tap the bouncing stone!

Hooray! You did it!

You're a real forest explorer!

Almost! Let's try once more.

Look, that square is sparkling! Try there.

Crunch! A carrot!

Oops! The path got tangled. Tap the round arrow!

Who do you want to play with?

Shh, this stone is sleeping. Play the bouncing stone first!

Oh! The Lion is in danger. Let's help him!

Beaver walks straight, like along a log.

Collect more stars, and this one will be yours!

The Beaver is worth five carrots.

The flag is just two squares up, but the Pony never walks straight. Can you get there in two jumps?

Checkmate is a check with no way out. The Lion can't step away, nobody can block, and nobody can take the attacker.

Once in a game, the Lion and a Beaver can move together. It's called castling: the Lion hides in the Beaver's house.

A Bunny who makes a big jump past a Sun Bunny can be taken in passing, as if he hopped just one square.

Stalemate is a draw: nobody wins. So when you are winning, watch out for it!

Hoo-hoo! Our animals are sleepy. Sweet dreams! See you soon!
```

## Список реплик

| # | Ключ | Что проверяем | Русский текст |
|---|---|---|---|
| 1 | `uhu.onboarding.welcome` | первое «Ух-ух!» — визитная карточка Уху, должно звучать как смешок | Ух-ух! Кто это тут? Заходи в лес! |
| 2 | `uhu.map.greeting.first` | знакомство: тёплое, дружелюбное | Привет, я Уху! Добро пожаловать! Нажми на прыгающий камешек! |
| 3 | `uhu.common.praise.2` | похвала: искренняя радость | Ура! Получилось! |
| 4 | `uhu.common.praise.6` | похвала подлиннее | Ты знаешь лес всё лучше и лучше! |
| 5 | `uhu.common.try_again.2` | «ещё раз»: легко, без разочарования | Почти! Давай ещё разок. |
| 6 | `uhu.common.hint.glow` | подсказка: как маленький секрет | Смотри, эта клетка сверкает! Попробуй туда. |
| 7 | `uhu.common.carrot.got` | звукоподражание «Хрум!» | Хрум! Морковка! |
| 8 | `uhu.common.oops` | «ой»: весело, не страшно | Ой! Тропинка запуталась. Нажми на круглую стрелку! |
| 9 | `uhu.play.choose` | вопрос: интонация вверх | С кем хочешь сыграть? |
| 10 | `uhu.map.lesson.locked` | «Тсс»: почти шёпотом | Тсс, этот камешек ещё спит. Сначала поиграй на прыгающем! |
| 11 | `uhu.board.check` | удивление, но не испуг | Ой! Льву грозит опасность. Давай ему поможем! |
| 12 | `uhu.lesson.beaver.t1.intro_2` | урок для малышей: медленно; в ru буква ё | Бобёр ходит прямо, как по брёвнышку. |
| 13 | `uhu.costume.common.hint` | в ru буква ё | Собери ещё звёздочек, и этот наряд будет твоим! |
| 14 | `uhu.lesson.values.j1.pony_choice_hint` | число | Бобёр стоит пять морковок. |
| 15 | `uhu.lesson.pony.j1.two_jumps` | длинная фраза с вопросом в конце | Флажок всего в двух клетках, но Пони не ходит прямо. Доберёшься за два прыжка? |
| 16 | `uhu.lesson.checkmate.j1.intro` | длинное объяснение (6–10 лет): паузы на запятых | Мат, это шах, от которого не спастись. Льву некуда уйти, нечем закрыться и некому взять нападающего. |
| 17 | `uhu.lesson.special.j1.intro` | шахматный термин: рокировка / qalaqurma | Один раз за партию Лев и Бобёр могут пойти вместе. Это называется рокировка: Лев прячется в домик Бобра. |
| 18 | `uhu.lesson.special.j3.intro` | шахматный термин: взятие на проходе | Если Зайчонок большим прыжком проскочил мимо Солнечного Зайчонка, его можно взять на проходе, как будто он прыгнул на одну клетку. |
| 19 | `uhu.lesson.draw.j1.intro_2` | шахматный термин: пат, ничья | Пат, это ничья: никто не выиграл. Поэтому, когда выигрываешь, будь осторожен! |
| 20 | `uhu.bedtime.sleepy` | экран сна: мягко и медленно | Ух-ух! Наши зверята хотят спать. Сладких снов! До скорой встречи! |
