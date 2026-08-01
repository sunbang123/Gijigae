from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "branding" / "gijigae_app_icon.png"
RES = ROOT / "android" / "app" / "src" / "main" / "res"

LEGACY_SIZES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

ADAPTIVE_SIZES = {
    "mdpi": 108,
    "hdpi": 162,
    "xhdpi": 216,
    "xxhdpi": 324,
    "xxxhdpi": 432,
}


def resized(image: Image.Image, size: int) -> Image.Image:
    return image.resize((size, size), Image.Resampling.LANCZOS)


def save_png(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, format="PNG", optimize=True)


def main() -> None:
    source = Image.open(SOURCE).convert("RGBA")
    if source.width != source.height:
        raise ValueError("The app icon source must be square.")

    for density, size in LEGACY_SIZES.items():
        save_png(
            resized(source, size),
            RES / f"mipmap-{density}" / "ic_launcher.png",
        )

    # Android adaptive icons reserve the outer area for launcher masks and
    # parallax. Keep the complete supplied artwork inside the central safe zone.
    for density, size in ADAPTIVE_SIZES.items():
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        artwork_size = round(size * 0.68)
        artwork = resized(source, artwork_size)
        inset = (size - artwork_size) // 2
        canvas.alpha_composite(artwork, (inset, inset))
        save_png(
            canvas,
            RES / f"drawable-{density}" / "ic_launcher_foreground.png",
        )

    print("Generated Android launcher icons from", SOURCE.relative_to(ROOT))


if __name__ == "__main__":
    main()
