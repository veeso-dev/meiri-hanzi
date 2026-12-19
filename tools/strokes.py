"""Rebuild the app's separate Arphic-licensed stroke resource."""
import hashlib
import json
from pathlib import Path
import sys
import urllib.request

IOS = Path(__file__).resolve().parents[1] / "ios"
REVISION = "bddc96d41bef78427ed0e034e9f7e31d71fd1b92"
SOURCE = f"https://raw.githubusercontent.com/skishore/makemeahanzi/{REVISION}/graphics.txt"
SHA256 = "a28c478b5178e98f67f510b2d52fde08a69dc664654ef43498253b9b764d46ee"


def main():
    if len(sys.argv) > 1:
        data = Path(sys.argv[1]).read_bytes()
    else:
        with urllib.request.urlopen(SOURCE, timeout=60) as response:
            data = response.read()
    if hashlib.sha256(data).hexdigest() != SHA256:
        raise ValueError("Unexpected graphics.txt digest")

    lessons = json.loads((IOS / "Shared/lessons.json").read_text(encoding="utf-8"))
    characters = {lesson["character"] for lesson in lessons}
    if len(characters) != len(lessons):
        raise ValueError("Duplicate characters")
    strokes = {}
    medians = {}
    for line in data.splitlines():
        record = json.loads(line)
        character = record["character"]
        if character in characters and record["strokes"]:
            if len(record["medians"]) != len(record["strokes"]):
                raise ValueError(f"Median count mismatch for {character}")
            strokes[character] = record["strokes"]
            medians[character] = record["medians"]
    missing = characters - strokes.keys()
    if missing:
        raise ValueError(f"Missing stroke data for {missing}")
    resource = {
        "notice": "2026-12-18 Meiri Hanzi selected lesson characters from Make Me a Hanzi and indexed outlines and medians by character. The website samples omit the medians. Copyright (C) 1999 Arphic Technology Co., Ltd. Redistributable under the Arphic Public License. See ARPHICPL.TXT.",
        "source": SOURCE,
        "strokes": strokes,
        "medians": medians,
    }
    (IOS / "App/strokes.json").write_text(
        json.dumps(resource, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    demo = {
        "notice": resource["notice"],
        "source": SOURCE,
        "samples": [
            {
                "character": item["character"],
                "pinyin": item["readings"][0]["pinyin"],
                "meanings": item["readings"][0]["meanings"],
                "strokes": strokes[item["character"]],
            }
            for item in lessons[:3]
        ],
    }
    assets = IOS.parent / "site/assets"
    (assets / "samples.json").write_text(
        json.dumps(demo, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (assets / "ARPHICPL.TXT").write_bytes((IOS / "App/ARPHICPL.TXT").read_bytes())


if __name__ == "__main__":
    main()
