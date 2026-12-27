import json
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
WP = ROOT / "assets" / "wallpaper"
WA = ROOT / "wallpaper" / "assets"
TMP = WP / "_tmp_live"
TMP.mkdir(parents=True, exist_ok=True)
WA.mkdir(parents=True, exist_ok=True)

W, H = 1920, 1080


def main():
    bg = Image.open(WA / "bg_1080p.png").convert("RGB")
    bg_arr = np.array(bg, dtype=np.float32)

    # 1. WINDOW MASK (white = outdoor sunlit glass panes, black = Gemini, mullions, books, laptop, desk)
    win = Image.new("L", (W, H), 0)
    wd = ImageDraw.Draw(win)
    # 4 huge classroom glass panes measured from scene_grid_1080.png
    wd.polygon([(92, 0), (280, 0), (282, 642), (92, 650)], fill=255)
    wd.polygon([(304, 0), (618, 0), (620, 620), (304, 638)], fill=255)
    wd.polygon([(644, 0), (1032, 0), (1032, 660), (644, 660)], fill=255)
    wd.polygon([(1066, 0), (1920, 0), (1920, 745), (1066, 745)], fill=255)

    # Subtract window horizontal bar & vertical mullions
    wd.polygon([(0, 0), (285, 0), (285, 92), (0, 118)], fill=0)
    # Window sill edge (below glass)
    wd.polygon([(0, 642), (1920, 742), (1920, H), (0, H)], fill=0)

    # Subtract Gemini silhouette (ears, hair, buns, headphones, cardigan, tail) generously so zero leaves cross her!
    gemini_poly = [
        (110, 560), (140, 520), (192, 535), (220, 630), (242, 700),
        (242, 860), (200, 930), (112, 860), (105, 680),
    ]
    wd.polygon(gemini_poly, fill=0)
    gemini_body = [
        (260, 880), (275, 680), (315, 560), (360, 480), (382, 360),
        (376, 250), (415, 200), (465, 195), (482, 115), (528, 70),
        (585, 128), (625, 102), (690, 130), (755, 106), (788, 170),
        (782, 232), (826, 265), (848, 345), (825, 420), (835, 520),
        (885, 610), (920, 780), (920, 900), (260, 900),
    ]
    wd.polygon(gemini_body, fill=0)

    # Subtract stacked 4 textbooks & silver laptop cleanly
    wd.polygon([(940, 588), (1175, 558), (1380, 622), (1380, 900), (940, 900)], fill=0)
    wd.polygon([(1392, 540), (1882, 585), (1882, 995), (1320, 995)], fill=0)

    # Subtract outer pane dark tree trunk foreground? No, leaves drift in front of trunk & canopy!
    win_soft = win.filter(ImageFilter.GaussianBlur(radius=2.0))
    win_soft.save(WA / "window_mask.png")

    # Preview overlay for visual inspection
    wa_arr = np.array(win_soft, dtype=np.float32)[:, :, None] / 255.0
    prev = bg_arr * (1.0 - wa_arr * 0.40) + np.array([60.0, 220.0, 255.0]) * (wa_arr * 0.40)
    Image.fromarray(np.clip(prev, 0, 255).astype(np.uint8)).save(TMP / "window_mask_preview.png")

    # 2. HAIR & TAIL SWAY MASK (strictly lower trailing lavender hair & fluffy tail tip, 0 on face/hands/books/laptop!)
    sway = Image.new("L", (W, H), 0)
    sd = ImageDraw.Draw(sway)
    # Fluffy cat tail upper-middle tip
    sd.ellipse((108, 525, 206, 725), fill=235)
    # Left trailing hair tips behind left bun & cardigan shoulder
    sd.ellipse((245, 455, 420, 710), fill=190)
    # Right trailing lower hair tips
    sd.ellipse((765, 415, 845, 560), fill=150)
    sway_soft = sway.filter(ImageFilter.GaussianBlur(radius=22))
    # Hard protect face/head/eyes box
    sa = np.array(sway_soft, dtype=np.float32)
    sa[160:485, 460:785] = 0.0
    Image.fromarray(sa.astype(np.uint8), mode="L").save(WA / "hair_sway_mask.png")

    # 3. SHIMMER MASK (delicate sparkle pulse on iced tea glass/caustics, star necklace, star hairclip)
    shim = Image.new("L", (W, H), 0)
    hd = ImageDraw.Draw(shim)
    hd.ellipse((242, 745, 408, 972), fill=210)   # Iced tea glass & golden caustic pool
    hd.ellipse((596, 616, 658, 678), fill=255)   # 4-point star necklace pendant
    hd.ellipse((742, 248, 808, 418), fill=255)   # Rainbow 4-point star hairclip + dangling stars
    shim_soft = shim.filter(ImageFilter.GaussianBlur(radius=16))
    shim_soft.save(WA / "shimmer_mask.png")

    meta = {
        "width": W,
        "height": H,
        "duration": 12.0,
        "face_box_4k": [720, 110, 1744, 1134],
        "blink_times": [3.8, 9.2],
        "blink_duration": 0.20,
    }
    (WA / "meta.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print("SAVED window_mask.png, hair_sway_mask.png, shimmer_mask.png, meta.json")


if __name__ == "__main__":
    main()
