#!/usr/bin/env python3
"""Render the AIRGAP SVG thumbnail to lossless PNG and high quality JPG.

Requires Pillow and a local Chrome or Edge install. The SVG is drawn at 2x
through a headless browser so no native Cairo library is needed on Windows.

Run: python assets/thumbnail/render_thumbnail.py
"""
import subprocess
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SVG = HERE / "airgap-thumbnail.svg"
HTML = HERE / "render.html"
BROWSERS = (
    Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
    Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
    Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
)


def find_browser() -> Path:
    for candidate in BROWSERS:
        if candidate.is_file():
            return candidate
    raise SystemExit("No Chrome or Edge install found.")


def main() -> None:
    browser = find_browser()
    png_2x = HERE / "airgap-thumbnail@2x.png"
    args = [
        str(browser),
        "--headless=new",
        "--disable-gpu",
        "--hide-scrollbars",
        "--force-device-scale-factor=1",
        f"--screenshot={png_2x}",
        "--window-size=2400,1260",
        HTML.as_uri(),
    ]
    subprocess.run(args, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    high_res = Image.open(png_2x).convert("RGB")
    high_res.save(HERE / "airgap-thumbnail@2x.jpg", quality=95, subsampling=0, optimize=True)

    web = high_res.resize((1200, 630), Image.LANCZOS)
    web.save(HERE / "airgap-thumbnail.png", optimize=True)
    web.save(HERE / "airgap-thumbnail.jpg", quality=95, subsampling=0, optimize=True)

    print("Rendered PNG and JPG at 1200x630 and 2400x1260")


if __name__ == "__main__":
    main()
