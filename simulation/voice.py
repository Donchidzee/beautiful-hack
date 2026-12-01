#!/usr/bin/env python3
"""Records every spoken line of index.html with Microsoft's neural voices, Isabella for Italian and Ava for English,
through edge-tts, and writes voice.js: the clips as base64, with each one's length in seconds.

Run after changing a line in the LINES block of index.html:
  pip install edge-tts && python3 voice.py
"""
import asyncio
import base64
import json
import os
import re
import subprocess
import tempfile

import edge_tts

HERE = os.path.dirname(os.path.abspath(__file__))
VOICES = {"it": "it-IT-IsabellaNeural", "en": "en-US-AvaNeural"}


def lines():
    page = open(os.path.join(HERE, "index.html"), encoding="utf-8").read()
    block = re.search(r"/\* LINES \*/(.*?)/\* END LINES \*/", page, re.S).group(1)
    return json.loads(block)


def length(path):
    """The clip's length in seconds, read with macOS's afinfo."""
    out = subprocess.run(["afinfo", path], capture_output=True, text=True, check=True).stdout
    return round(float(re.search(r"estimated duration: ([0-9.]+)", out).group(1)), 2)


async def record(text, voice, path):
    await edge_tts.Communicate(text, voice, rate="+4%").save(path)


async def main():
    voice = {"length": {}}
    with tempfile.TemporaryDirectory() as folder:
        for lang, texts in lines().items():
            clips, lengths = [], []
            for index, text in enumerate(texts):
                path = os.path.join(folder, f"{lang}-{index}.mp3")
                await record(text, VOICES[lang], path)
                clips.append(base64.b64encode(open(path, "rb").read()).decode())
                lengths.append(length(path))
            voice[lang] = clips
            voice["length"][lang] = lengths
            print(f"{lang}: {len(clips)} lines, {sum(lengths):.1f} s")
    with open(os.path.join(HERE, "voice.js"), "w", encoding="utf-8") as file:
        file.write("// Recorded by voice.py: every line of index.html, in Isabella's and Ava's voices.\n")
        file.write("window.FSVoice = " + json.dumps(voice, separators=(",", ":")) + ";\n")


asyncio.run(main())
