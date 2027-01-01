#!/usr/bin/env python3
"""Generates Uhu's English voice lines with Azure Speech (D-038). macOS only.

Writes assets/audio/en/{key}.m4a. The key and region of your Speech resource
are read from AZURE_SPEECH_KEY and AZURE_SPEECH_REGION, or from `.env` in the
project root (ignored by git). Only the line texts are sent to Azure.

    python3 tools/azure_voice.py --only uhu.lesson.board.t1.
    python3 tools/azure_voice.py --dry-run
    python3 tools/azure_voice.py

Finished lines are skipped, so an interrupted run can simply be repeated.
"""

import argparse
import hashlib
import json
import os
import ssl
import subprocess
import sys
import time
import urllib.error
import urllib.request
from xml.sax.saxutils import escape

import elevenlabs_voice as common

VOICE = "en-US-Tiana:DragonHDFlashLatestNeural"
FORMAT = "riff-24khz-16bit-mono-pcm"


def setting(name):
    value = os.environ.get(name, "").strip()
    env = common.ROOT / ".env"
    if not value and env.exists():
        for line in env.read_text(encoding="utf-8").splitlines():
            key, _, text = line.partition("=")
            if key.strip() == name:
                value = text.strip().strip("\"'")
    if not value:
        raise common.Stop(f"Put {name}=... into .env")
    return value


def tls_context():
    """Certificate checking stays on. python.org builds on macOS ship without
    a CA bundle until it is installed, so fall back to the system one."""
    context = ssl.create_default_context()
    if not context.cert_store_stats()["x509_ca"] and os.path.exists("/etc/ssl/cert.pem"):
        context.load_verify_locations("/etc/ssl/cert.pem")
    return context


def synthesize(text, voice, key, region, attempts=6):
    ssml = (
        "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' "
        f"xml:lang='en-US'><voice name='{voice}'>{escape(text)}</voice></speak>")
    req = urllib.request.Request(
        f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1",
        data=ssml.encode(),
        headers={"Ocp-Apim-Subscription-Key": key,
                 "Content-Type": "application/ssml+xml",
                 "X-Microsoft-OutputFormat": FORMAT,
                 "User-Agent": "voice-line-export"})
    for attempt in range(1, attempts + 1):
        try:
            with urllib.request.urlopen(req, timeout=120, context=tls_context()) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            message = f"HTTP {error.code} {error.reason}"
            if error.code in (401, 403):
                raise common.Stop(f"{message}: check the key and region")
            if error.code != 429 and error.code < 500:
                raise RuntimeError(message)
        except (urllib.error.URLError, TimeoutError) as error:
            message = str(error)
        if attempt == attempts:
            raise RuntimeError(message)
        time.sleep(2**attempt)  # The free tier allows 20 requests a minute.


def run(args):
    lines = json.loads(common.LINES.read_text(encoding="utf-8"))["lines"]
    state = (json.loads(common.STATE.read_text(encoding="utf-8"))
             if common.STATE.exists() else {})
    jobs, kept = [], 0
    for key in common.select(lines, args):
        text = lines[key]["en"]
        stamp = hashlib.sha256(
            json.dumps(["azure", text, args.voice]).encode()).hexdigest()[:16]
        name = f"en/{key}"
        target = common.ROOT / f"assets/audio/en/{key}.m4a"
        if target.exists() and not args.force:
            if name not in state:
                kept += 1
                continue
            if state[name] == stamp:
                continue
        jobs.append((name, text, stamp, target))
    if args.limit:
        jobs = jobs[:args.limit]
    print(f"{len(jobs)} lines to make, "
          f"{sum(len(job[1]) for job in jobs)} characters.")
    if kept:
        print(f"{kept} recordings from elsewhere are kept (--force replaces).")
    if args.dry_run or not jobs:
        return 0

    key, region = setting("AZURE_SPEECH_KEY"), setting("AZURE_SPEECH_REGION")
    failed = 0
    for number, (name, text, stamp, target) in enumerate(jobs, 1):
        try:
            audio = synthesize(text, args.voice, key, region)
            common.save_m4a(audio, target, args.bitrate, suffix="wav")
        except (RuntimeError, subprocess.CalledProcessError) as error:
            failed += 1
            print(f"[{number}/{len(jobs)}] FAILED {name}: {error}")
            continue
        state[name] = stamp
        common.STATE.write_text(
            json.dumps(state, indent=1, sort_keys=True) + "\n",
            encoding="utf-8")
        print(f"[{number}/{len(jobs)}] {name}")
    print(f"Done: {len(jobs) - failed} made, {failed} failed.")
    return 1 if failed else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--voice", default=VOICE)
    parser.add_argument("--only", nargs="+", metavar="PREFIX")
    parser.add_argument("--first-pass", action="store_true")
    parser.add_argument("--limit", type=int)
    parser.add_argument("--bitrate", type=int, default=64000)
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    args.sample = False
    try:
        return run(args)
    except common.Stop as error:
        print(error, file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
