#!/usr/bin/env python3
"""Joins src/ into one playable index.html.

  python3 build.py         uses vendor/three.min.js, so the game works offline
  python3 build.py --cdn   loads three.js from cdnjs, giving a single stand-alone page
"""
import pathlib, sys

root = pathlib.Path(__file__).resolve().parent
page = (root / "src/page.html").read_text(encoding="utf-8")
code = "".join(p.read_text(encoding="utf-8") for p in sorted((root / "src").glob("[0-9][0-9]-*.js")))
page = page.replace("/*GAME*/\n", code)
if "--cdn" not in sys.argv:
    cdn = "https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"
    assert cdn in page
    page = page.replace(cdn, "vendor/three.min.js")
out = root / ("index-cdn.html" if "--cdn" in sys.argv else "index.html")
out.write_text(page, encoding="utf-8")
print(f"Built {out.name}, {len(page) // 1024} KB")
