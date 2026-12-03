#!/usr/bin/env python3
"""Checks every store asset against Google Play's limits, writes a JPEG-free,
alpha-free copy where Play needs one, prints the listing text lengths and
builds store/approved-hai-play-assets.zip.

    python3 tool/store/verify_and_zip.py
"""
import os
import re
import sys
import zipfile

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
STORE = os.path.join(ROOT, "store")
ASSETS = os.path.join(STORE, "assets")
ZIP = os.path.join(STORE, "approved-hai-play-assets.zip")

problems = []


def check(cond, msg):
    print(("  ok   " if cond else "  FAIL ") + msg)
    if not cond:
        problems.append(msg)


def flatten_rgb(path):
    """Play wants the feature graphic as 24-bit PNG (no alpha); screenshots too."""
    im = Image.open(path)
    if im.mode != "RGB":
        im.convert("RGB").save(path, optimize=True)


def main():
    print("Icon")
    p = os.path.join(ASSETS, "icon-512.png")
    im = Image.open(p)
    check(im.size == (512, 512), f"icon-512.png is 512x512 ({im.size})")
    check(im.mode in ("RGBA", "RGB"), f"icon-512.png is 32-bit/24-bit PNG ({im.mode})")
    if im.mode == "RGBA":
        lo, hi = im.getchannel("A").getextrema()
        check(lo == 255, "icon-512.png is fully opaque (Play applies its own mask)")
    check(os.path.getsize(p) <= 1024 * 1024, f"icon-512.png <= 1 MB ({os.path.getsize(p) // 1024} KB)")
    p = os.path.join(ASSETS, "icon", "icon-1024.png")
    check(Image.open(p).size == (1024, 1024), "icon/icon-1024.png is 1024x1024")
    for name in ("adaptive-foreground", "adaptive-background", "adaptive-monochrome"):
        p = os.path.join(ASSETS, "icon", name + ".png")
        check(Image.open(p).size == (1024, 1024), f"icon/{name}.png is 1024x1024")

    print("Feature graphic")
    p = os.path.join(ASSETS, "feature-graphic.png")
    flatten_rgb(p)
    im = Image.open(p)
    check(im.size == (1024, 500), f"feature-graphic.png is 1024x500 ({im.size})")
    check(im.mode == "RGB", "feature-graphic.png has no alpha (24-bit)")
    check(os.path.getsize(p) <= 15 * 1024 * 1024, "feature-graphic.png <= 15 MB")

    print("Phone screenshots")
    d = os.path.join(ASSETS, "screenshots", "phone")
    shots = sorted(f for f in os.listdir(d) if f.endswith(".png"))
    check(2 <= len(shots) <= 8, f"{len(shots)} phone screenshots (Play: 2-8)")
    for f in shots:
        p = os.path.join(d, f)
        flatten_rgb(p)
        im = Image.open(p)
        w, h = im.size
        ok = 320 <= min(w, h) and max(w, h) <= 3840 and max(w, h) <= 2 * min(w, h) + 1 and min(w, h) >= 1080
        check(ok, f"{f}: {w}x{h}, 9:16, >=1080 px short side, {os.path.getsize(p) // 1024} KB (<= 8 MB)")
        check(os.path.getsize(p) <= 8 * 1024 * 1024, f"{f} <= 8 MB")

    print("Listing text")
    guide = open(os.path.join(STORE, "PLAY_CONSOLE_GUIDE.md"), encoding="utf-8").read()
    for label, limit in (("APP_NAME", 30), ("SHORT_DESCRIPTION", 80), ("FULL_DESCRIPTION", 4000), ("RELEASE_NOTES", 500)):
        m = re.search(r"<!-- %s -->\n```text\n(.*?)\n```" % label, guide, re.S)
        if not m:
            check(False, f"{label} block found in PLAY_CONSOLE_GUIDE.md")
            continue
        n = len(m.group(1))
        check(n <= limit, f"{label}: {n}/{limit} characters")

    print("Zip")
    files = []
    for base, _, names in os.walk(ASSETS):
        for n in sorted(names):
            if n.startswith(".") or n.startswith("preview-"):
                continue
            files.append(os.path.join(base, n))
    for n in ("site/index.html", "site/privacy-policy.html", "site/terms.html"):
        p = os.path.join(STORE, n)
        if os.path.exists(p):
            files.append(p)
    for n in ("PLAY_CONSOLE_GUIDE.md", "privacy-policy.md", "privacy-policy.html", "terms.md", "terms.html", "README.md"):
        p = os.path.join(STORE, n)
        if os.path.exists(p):
            files.append(p)
    if os.path.exists(ZIP):
        os.remove(ZIP)
    with zipfile.ZipFile(ZIP, "w", zipfile.ZIP_DEFLATED) as z:
        for p in files:
            z.write(p, os.path.join("approved-hai-play-assets", os.path.relpath(p, STORE)))
    print(f"  wrote {os.path.relpath(ZIP, ROOT)} ({len(files)} files, {os.path.getsize(ZIP) // 1024} KB)")

    if problems:
        print(f"\n{len(problems)} problem(s):")
        for p in problems:
            print("  - " + p)
        sys.exit(1)
    print("\nAll store assets pass.")


if __name__ == "__main__":
    main()
