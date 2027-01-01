# ElevenLabs ilə Uhunun səsini yaratmaq

## 0. Əvvəlcə: icazə (vacibdir)

ElevenLabs-in [istifadə qaydaları](https://elevenlabs.io/use-policy) (09.10.2026) 18 yaşdan kiçiklər üçün nəzərdə tutulmuş tətbiqləri qadağan edir, "unless we have assessed and approved them in writing" (yəni yalnız yazılı təsdiqlə). Chess Paws 3–10 yaş üçündür. Təsdiqsiz istifadə hesabın bağlanmasına və yaradılmış səslərdən istifadə hüququnun itməsinə səbəb ola bilər. ElevenLabs dəstəyinə bu məktubu göndərin:

> Subject: Written approval request: pre-generated audio in a children's app
>
> Hello,
>
> I am building Chess Paws, an iOS and Android app that teaches chess to children aged 3–10. Under section 1 of your Use Policy ("Protection of Minors"), I am asking for your written approval.
>
> How I would use ElevenLabs: I generate about 1,130 short narration lines per language (Azerbaijani, Russian, English) on my own computer and ship them as audio files inside the app. Children never interact with ElevenLabs: the app makes no API calls, has no network permission, no ads and no analytics. No voice recordings or personal data of children are collected or sent to you. I use library voices only and clone no one.
>
> Could you confirm in writing that this use is allowed, and tell me which plan it requires?
>
> Thank you

## 1. Plan

Kommersiya lisenziyası Starter planından başlayır; Free planla yaradılan səsləri tətbiqə qoymaq olmaz. Eleven v3: 1 simvol = 1 kredit.

| Nə | Sətir | Simvol (az + ru + en) |
|---|---|---|
| Pulsuz hissənin sətirləri (`--first-pass`) | 523 × 3 | ≈ 53 000 |
| Hamısı | 1129 × 3 | ≈ 124 000 |

Creator planı ayda 121 000 kredit verir: hamısı üçün bir az çatmır, üstəlik təkrar cəhdlər də kredit yeyir. Əlavə kredit alın və ya qalanını növbəti ay yaradın. Qiymətlər: [elevenlabs.io/pricing](https://elevenlabs.io/pricing).

## 2. API açarı

ElevenLabs → Developers → API Keys → Create. Text to Speech və Voices (read) icazəsi bəsdir. Layihənin kök qovluğunda `.env` faylı yaradın (git-ə düşmür):

```
ELEVENLABS_API_KEY=buraya_açar
```

Açarı çatda heç kimə göndərməyin.

## 3. Səs seçimi

Voice Library-də uşaq kitabı tərzində, isti bir səs tapın (`children`, `storyteller`, `warm`) və "My Voices"-ə əlavə edin. Sonra ID-sini tapın:

```bash
python3 tools/elevenlabs_voice.py voices
```

20 sınaq sətri yaradın (təxminən 3 300 kredit):

```bash
python3 tools/elevenlabs_voice.py generate --voice VOICE_ID --sample
```

Faylları `assets/audio/{az,ru,en}/` qovluğunda dinləyin. Azərbaycan dilini xüsusi yoxlayın: türk aksenti, vurğu, ə/ğ/ı. Bəyənmədinizsə, başqa `--voice` ilə eyni əmri yenidən işə salın. Hər dilə ayrı səs də vermək olar: `--voice-az`, `--voice-ru`, `--voice-en`.

## 4. Hamısını yaratmaq

Əvvəlcə say (kredit xərcləmir):

```bash
python3 tools/elevenlabs_voice.py generate --voice VOICE_ID --dry-run
```

Sonra yaradın:

```bash
python3 tools/elevenlabs_voice.py generate --voice VOICE_ID
```

Kəsilsə, eyni əmri təkrar edin: hazır sətirlər ötürülür. Tək bir sətri yenidən yaratmaq: `--only uhu.common.oops --force`. Sınaq sətirləri eyni səs və ayarla təkrar yaradılmır.

## 5. Yoxlama

```bash
dart run tools/voice_lines.dart missing --strict
```

Sonra tətbiqi telefonda işə salıb dinləyin. Hamısı birlikdə tətbiqin ölçüsünü təxminən 100 MB artıra bilər (təxmindir). Kiçik fayl istəyirsinizsə, `--bitrate 48000` seçimini ilk dəfədən verin: sonradan dəyişmək yenidən kredit xərcləyir.
