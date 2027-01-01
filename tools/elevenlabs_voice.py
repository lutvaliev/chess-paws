#!/usr/bin/env python3
"""Generates Uhu's voice lines with ElevenLabs (D-038). macOS only.

Reads assets/content/voice_lines.json and writes
assets/audio/{lang}/{key}.m4a. Needs no packages: Python 3 and `afconvert`.

The API key is read from ELEVENLABS_API_KEY or from `.env` in the project
root (ignored by git). Only the line texts are sent to ElevenLabs.

    python3 tools/elevenlabs_voice.py voices
    python3 tools/elevenlabs_voice.py generate --voice ID --sample
    python3 tools/elevenlabs_voice.py generate --voice ID --dry-run
    python3 tools/elevenlabs_voice.py generate --voice ID

Finished lines are skipped, so an interrupted run can simply be repeated.
A line is made again when its text, voice or settings change, or with
--force. A recording this script did not make is never replaced without
--force.
"""

import argparse
import array
import hashlib
import json
import math
import os
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LINES = ROOT / "assets/content/voice_lines.json"
STATE = ROOT / "tools/elevenlabs_state.json"
API = "https://api.elevenlabs.io"
LANGUAGES = ("az", "ru", "en")
MODEL = "eleven_v3"  # The GA model that lists Azerbaijani and was checked.
FORMAT = "mp3_44100_128"
RATE = 44100

# The MVP-F recording pass of docs/ASSET_PROMPTS.md §6.3.
FIRST_PASS = (
    "uhu.lesson.board.", "uhu.lesson.bunny.", "uhu.lesson.beaver.",
    "uhu.minigame.carrots.", "uhu.minigame.hide", "uhu.minigame.collect_carrots",
    "uhu.minigame.common", "uhu.minigame.hub", "uhu.common.", "uhu.map.",
    "uhu.board.", "uhu.daily.", "uhu.rewards.", "uhu.costume.", "uhu.theme.",
    "uhu.bedtime.", "uhu.onboarding.", "uhu.gate.", "uhu.play.choose",
    "uhu.play.hint", "uhu.play.hedgehog.", "uhu.sticker.",
)

# The 20 lines of docs/l10n/VOICE_SAMPLE.md, for choosing a voice.
SAMPLE = (
    "uhu.onboarding.welcome", "uhu.map.greeting.first", "uhu.common.praise.2",
    "uhu.common.praise.6", "uhu.common.try_again.2", "uhu.common.hint.glow",
    "uhu.common.carrot.got", "uhu.common.oops", "uhu.play.choose",
    "uhu.map.lesson.locked", "uhu.board.check", "uhu.lesson.beaver.t1.intro_2",
    "uhu.costume.common.hint", "uhu.lesson.values.j1.pony_choice_hint",
    "uhu.lesson.pony.j1.two_jumps", "uhu.lesson.checkmate.j1.intro",
    "uhu.lesson.special.j1.intro", "uhu.lesson.special.j3.intro",
    "uhu.lesson.draw.j1.intro_2", "uhu.bedtime.sleepy",
)


class Stop(Exception):
    """An error that would repeat for every following line."""


def api_key():
    key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    env = ROOT / ".env"
    if not key and env.exists():
        for line in env.read_text(encoding="utf-8").splitlines():
            name, _, value = line.partition("=")
            if name.strip() == "ELEVENLABS_API_KEY":
                key = value.strip().strip("\"'")
    if not key:
        raise Stop("No API key: put ELEVENLABS_API_KEY=... into .env")
    return key


def request(path, key, body=None, attempts=5):
    data = None if body is None else json.dumps(body).encode()
    headers = {"xi-api-key": key, "Content-Type": "application/json"}
    for attempt in range(1, attempts + 1):
        try:
            req = urllib.request.Request(API + path, data=data, headers=headers)
            with urllib.request.urlopen(req, timeout=120) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            detail = error.read().decode("utf-8", "replace")[:400]
            message = f"HTTP {error.code}: {detail}"
            if error.code in (401, 402, 403) or "quota_exceeded" in detail:
                raise Stop(message)
            if error.code != 429 and error.code < 500:
                raise RuntimeError(message)
        except (urllib.error.URLError, TimeoutError) as error:
            message = str(error)
        if attempt == attempts:
            raise RuntimeError(message)
        time.sleep(2**attempt)


def polish(samples):
    """Trims silence and evens out loudness (about -18 dBFS RMS, peak -1)."""
    peak = max((abs(s) for s in samples), default=0)
    if peak == 0:
        raise RuntimeError("the generated sound is silent")
    threshold = max(peak * 0.01, 60)
    first = next(i for i, s in enumerate(samples) if abs(s) > threshold)
    last = next(i for i in range(len(samples) - 1, -1, -1)
                if abs(samples[i]) > threshold)
    voiced = samples[first:last + 1]
    loud = [s for s in voiced if abs(s) > threshold]
    rms = math.sqrt(sum(s * s for s in loud) / len(loud))
    gain = min(32767 * 10 ** (-18 / 20) / rms,
               32767 * 10 ** (-1 / 20) / max(abs(s) for s in voiced))
    out = array.array("h", [0] * int(RATE * 0.05))
    out.extend(int(s * gain) for s in voiced)
    out.extend([0] * int(RATE * 0.15))
    return out


def afconvert(*args):
    subprocess.run(["afconvert", *map(str, args)], check=True,
                   capture_output=True)


def save_m4a(audio, target, bitrate, suffix="mp3"):
    with tempfile.TemporaryDirectory() as folder:
        source, raw, done, result = (
            Path(folder, n) for n in (f"in.{suffix}", "raw.wav", "out.wav", "out.m4a"))
        source.write_bytes(audio)
        afconvert("-f", "WAVE", "-d", f"LEI16@{RATE}", "-c", 1, source, raw)
        with wave.open(str(raw)) as reader:
            samples = array.array("h", reader.readframes(reader.getnframes()))
        with wave.open(str(done), "wb") as writer:
            writer.setnchannels(1)
            writer.setsampwidth(2)
            writer.setframerate(RATE)
            writer.writeframes(polish(samples).tobytes())
        afconvert("-f", "m4af", "-d", "aac", "-b", bitrate, done, result)
        target.parent.mkdir(parents=True, exist_ok=True)
        part = target.with_suffix(".part")
        part.write_bytes(result.read_bytes())
        part.replace(target)


def select(lines, args):
    keys = [k for k in lines if not k.startswith("uhu.playground.")]
    if args.sample:
        keys = [k for k in keys if k in SAMPLE]
    if args.first_pass:
        keys = [k for k in keys if k.startswith(FIRST_PASS)]
    if args.only:
        keys = [k for k in keys if k.startswith(tuple(args.only))]
    return keys


def generate(args):
    lines = json.loads(LINES.read_text(encoding="utf-8"))["lines"]
    state = (json.loads(STATE.read_text(encoding="utf-8"))
             if STATE.exists() else {})
    voices = {l: getattr(args, f"voice_{l}") or args.voice for l in args.lang}
    missing = [l for l, v in voices.items() if not v]
    if missing:
        raise Stop(f"No voice for {', '.join(missing)}: use --voice ID")
    settings = {"stability": args.stability, "speed": args.speed}

    jobs, kept = [], 0
    for language in args.lang:
        for key in select(lines, args):
            text = lines[key][language]
            stamp = hashlib.sha256(json.dumps(
                [text, voices[language], MODEL, settings],
                ensure_ascii=False).encode()).hexdigest()[:16]
            name = f"{language}/{key}"
            target = ROOT / f"assets/audio/{language}/{key}.m4a"
            if target.exists() and not args.force:
                if name not in state:
                    kept += 1
                    continue
                if state[name] == stamp:
                    continue
            jobs.append((name, language, text, stamp, target))
    if args.limit:
        jobs = jobs[:args.limit]

    characters = sum(len(job[2]) for job in jobs)
    print(f"{len(jobs)} lines to make, {characters} characters "
          f"(about as many credits).")
    if kept:
        print(f"{kept} recordings from elsewhere are kept (--force replaces).")
    if args.dry_run or not jobs:
        return 0

    key = api_key()
    failed = []
    for number, (name, language, text, stamp, target) in enumerate(jobs, 1):
        try:
            mp3 = request(
                f"/v1/text-to-speech/{voices[language]}?output_format={FORMAT}",
                key,
                {"text": text, "model_id": MODEL, "language_code": language,
                 "voice_settings": settings},
            )
            save_m4a(mp3, target, args.bitrate)
        except (RuntimeError, subprocess.CalledProcessError) as error:
            failed.append(name)
            print(f"[{number}/{len(jobs)}] FAILED {name}: {error}")
            continue
        state[name] = stamp
        STATE.write_text(json.dumps(state, indent=1, sort_keys=True) + "\n",
                         encoding="utf-8")
        print(f"[{number}/{len(jobs)}] {name}")
    print(f"Done: {len(jobs) - len(failed)} made, {len(failed)} failed.")
    return 1 if failed else 0


def import_files(args):
    """Converts files downloaded from the website, named 01.mp3, 02.mp3 ...
    in the order of the keys, into the app's recordings."""
    lines = json.loads(LINES.read_text(encoding="utf-8"))["lines"]
    keys = [k for k in lines if k.startswith(tuple(args.only))]
    folder = Path(args.folder).expanduser()
    made = 0
    for number, key in enumerate(keys, 1):
        source = folder / f"{number:02}.mp3"
        if not source.exists():
            print(f"missing {source.name}: {lines[key][args.lang]}")
            continue
        target = ROOT / f"assets/audio/{args.lang}/{key}.m4a"
        save_m4a(source.read_bytes(), target, 64000)
        made += 1
        print(f"{source.name} -> {args.lang}/{key}.m4a")
    print(f"{made} of {len(keys)} imported.")
    return 0 if made else 1


def voices(args):
    data = json.loads(request("/v1/voices", api_key()))
    for voice in data["voices"]:
        labels = ", ".join(str(v) for v in (voice.get("labels") or {}).values())
        print(f"{voice['voice_id']}  {voice['name']}  [{labels}]")
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("voices", help="list the voices of your account")
    make = commands.add_parser("generate", help="make the recordings")
    make.add_argument("--voice", help="voice ID for all languages")
    for language in LANGUAGES:
        make.add_argument(f"--voice-{language}", help=f"voice ID for {language}")
    make.add_argument("--lang", nargs="+", choices=LANGUAGES,
                      default=list(LANGUAGES))
    make.add_argument("--sample", action="store_true",
                      help="only the 20 lines for choosing a voice")
    make.add_argument("--first-pass", action="store_true",
                      help="only the lines of the free tier")
    make.add_argument("--only", nargs="+", metavar="PREFIX",
                      help="only keys starting with these")
    make.add_argument("--limit", type=int, help="at most this many lines")
    make.add_argument("--stability", type=float, default=0.5,
                      choices=(0.0, 0.5, 1.0))
    make.add_argument("--speed", type=float, default=0.95)
    make.add_argument("--bitrate", type=int, default=64000)
    make.add_argument("--force", action="store_true")
    make.add_argument("--dry-run", action="store_true",
                      help="only count lines and characters")
    bring = commands.add_parser("import", help="convert downloaded mp3 files")
    bring.add_argument("folder", help="folder with 01.mp3, 02.mp3 ...")
    bring.add_argument("--lang", required=True, choices=LANGUAGES)
    bring.add_argument("--only", required=True, nargs="+", metavar="PREFIX")
    args = parser.parse_args()
    try:
        commands_run = {"voices": voices, "generate": generate,
                        "import": import_files}
        return commands_run[args.command](args)
    except Stop as error:
        print(error, file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
