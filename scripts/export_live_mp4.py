import functools
import http.server
import io
import socketserver
import subprocess
import threading
import time
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent.parent
WEB_DIR = ROOT / "wallpaper"
OUT_MP4 = ROOT / "assets" / "wallpaper" / "gemini_classroom_ginkgo_live_1080p_60fps.mp4"
OUT_QA = ROOT / "assets" / "wallpaper" / "qa_live_keyframes.png"

FPS = 60
DURATION = 12.0
TOTAL_FRAMES = int(FPS * DURATION)  # 720 frames


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, format, *args):
        pass


def start_server():
    handler = functools.partial(QuietHandler, directory=str(WEB_DIR))
    httpd = socketserver.TCPServer(("127.0.0.1", 0), handler)
    port = httpd.server_address[1]
    t = threading.Thread(target=httpd.serve_forever, daemon=True)
    t.start()
    return httpd, port


def main():
    httpd, port = start_server()
    url = f"http://127.0.0.1:{port}/index.html?render=1&duration={DURATION}"
    print(f"Serving {WEB_DIR} at {url}", flush=True)

    ffmpeg_cmd = [
        "ffmpeg", "-y",
        "-f", "image2pipe",
        "-vcodec", "png",
        "-r", str(FPS),
        "-i", "-",
        "-c:v", "libx264",
        "-profile:v", "high",
        "-level", "4.2",
        "-pix_fmt", "yuv420p",
        "-crf", "15",
        "-preset", "medium",
        "-movflags", "+faststart",
        str(OUT_MP4),
    ]
    ff = subprocess.Popen(ffmpeg_cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)

    kf_indices = {0: "t = 0.00s（首帧）", 180: "t = 3.00s", 360: "t = 6.00s", 719: "t = 11.98s（末帧 · 无缝闭环）"}
    keyframes = {}
    frame0_arr = None
    last_arr = None

    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(
                channel="msedge",
                headless=True,
                args=[
                    "--use-gl=angle",
                    "--enable-webgl",
                    "--ignore-gpu-blocklist",
                    "--disable-dev-shm-usage",
                ],
            )
            page = browser.new_page(viewport={"width": 1920, "height": 1080}, device_scale_factor=1)
            errors = []
            page.on("console", lambda msg: errors.append(msg.text) if msg.type == "error" else None)
            page.on("pageerror", lambda err: errors.append(str(err)))

            page.goto(url, wait_until="networkidle")
            page.wait_for_function("() => window.__WALLPAPER_READY__ === true || !!window.__WALLPAPER_ERROR__", timeout=25000)
            err = page.evaluate("() => window.__WALLPAPER_ERROR__ || null")
            if err:
                raise RuntimeError(f"Wallpaper WebGL2 init error: {err}")
            print("WebGL2 LIVE WALLPAPER READY — capturing 720 frames @ 60fps...", flush=True)

            t_start = time.time()
            for idx in range(TOTAL_FRAMES):
                t_sec = idx / float(FPS)
                page.evaluate("t => window.renderAtTime(t)", t_sec)
                png_bytes = page.screenshot(type="png")
                ff.stdin.write(png_bytes)

                if idx in kf_indices:
                    im = Image.open(io.BytesIO(png_bytes)).convert("RGB")
                    keyframes[idx] = im
                    if idx == 0:
                        frame0_arr = np.array(im, dtype=np.float32)
                    if idx == TOTAL_FRAMES - 1:
                        last_arr = np.array(im, dtype=np.float32)

                if (idx + 1) % 120 == 0 or idx == TOTAL_FRAMES - 1:
                    elapsed = time.time() - t_start
                    print(f"  Rendered {idx + 1}/{TOTAL_FRAMES} frames ({elapsed:.1f}s)", flush=True)

            browser.close()
    finally:
        ff.stdin.close()
        stderr = ff.stderr.read().decode("utf-8", errors="ignore")
        rc = ff.wait()
        httpd.shutdown()
        if rc != 0:
            raise RuntimeError(f"ffmpeg failed (rc={rc}):\n{stderr[-800:]}")

    # Seamless loop MSE check
    if frame0_arr is not None and last_arr is not None:
        mse = float(np.mean((frame0_arr - last_arr) ** 2))
        print(f"SEAMLESS_LOOP_MSE(frame0 vs frame719) = {mse:.3f}", flush=True)

    # Save 4-up QA keyframes sheet
    qa = Image.new("RGB", (1920, 1080), (26, 24, 34))
    qd = ImageDraw.Draw(qa)
    font_path = Path(r"C:\Windows\Fonts\msyhbd.ttc")
    font = ImageFont.truetype(str(font_path), 22) if font_path.exists() else ImageFont.load_default()
    pw, ph = 930, 500
    for i, (idx, label) in enumerate(kf_indices.items()):
        r, c = divmod(i, 2)
        px, py = 20 + c * (pw + 20), 20 + r * (ph + 20)
        qd.rounded_rectangle((px, py, px + pw, py + ph), radius=10, fill=(38, 34, 48), outline=(120, 110, 150), width=2)
        sub = keyframes[idx].copy()
        sub.thumbnail((pw - 16, ph - 48), Image.Resampling.LANCZOS)
        qa.paste(sub, (px + (pw - sub.width) // 2, py + 40 + (ph - 48 - sub.height) // 2))
        qd.text((px + 14, py + 10), label, fill=(252, 246, 232), font=font)
    qa.save(OUT_QA, "PNG", optimize=True)
    print(f"SAVED MP4: {OUT_MP4} ({OUT_MP4.stat().st_size / 1024 / 1024:.2f} MB)", flush=True)
    print(f"SAVED QA: {OUT_QA}", flush=True)


if __name__ == "__main__":
    main()
