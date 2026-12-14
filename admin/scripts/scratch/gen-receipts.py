"""Draws the demo receipts. Plain transfer-confirmation screenshots, dark, with
an amount, a date and a reference, so a reviewer sees a receipt and not a photo.
The footer says it is demo data, because it is."""
import pathlib
from PIL import Image, ImageDraw, ImageFont

FONT_DIR = "/usr/share/fonts/truetype/dejavu/"
OUT = pathlib.Path("/downloads/demo-receipts")
W, H = 720, 1280
BG, CARD, LINE = (10, 10, 12), (18, 18, 22), (34, 34, 42)
FG, DIM, GREEN, RED = (245, 245, 247), (138, 138, 150), (54, 200, 120), (229, 57, 53)


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_DIR + ("DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"), size)


def receipt(path, amount, date, reference, sender, note):
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)
    draw.text((36, 30), "01:12", font=font(24), fill=DIM)
    draw.text((W - 150, 32), "5G   88%", font=font(22), fill=DIM)
    draw.rounded_rectangle((36, 96, 100, 160), radius=18, fill=RED)
    draw.text((58, 108), "\u2191", font=font(38, True), fill=(255, 255, 255))
    draw.text((120, 100), "Transfer", font=font(30, True), fill=FG)
    draw.text((120, 138), "confirmation", font=font(30, True), fill=FG)
    draw.text((36, 220), amount, font=font(60, True), fill=FG)
    draw.rounded_rectangle((36, 312, 240, 356), radius=22, fill=(20, 52, 36))
    draw.text((58, 320), "Completed", font=font(24, True), fill=GREEN)
    draw.line((36, 396, W - 36, 396), fill=LINE, width=2)
    rows = [("Date", date), ("Reference", reference), ("From", sender), ("To", "FIT CLUB  \u2022\u2022\u2022\u2022 1093"), ("Note", note)]
    y = 432
    for label, value in rows:
        draw.text((36, y), label, font=font(22), fill=DIM)
        draw.text((36, y + 34), value, font=font(27), fill=FG)
        y += 100
    draw.line((36, y + 12, W - 36, y + 12), fill=LINE, width=2)
    draw.rounded_rectangle((36, y + 52, W - 36, y + 196), radius=20, fill=CARD)
    draw.text((62, y + 78), "Funds are with the recipient.", font=font(26), fill=FG)
    draw.text((62, y + 122), "This confirmation is the receipt for the transfer.", font=font(21), fill=DIM)
    draw.text((36, H - 84), "Demo receipt for the admin console. Not a real transfer.", font=font(20), fill=(92, 92, 102))
    img.save(path, optimize=True)
    return path


VARIANTS = [
    ("demo-receipt-1.png", "1,500.00 EGP", "14 Dec 2026, 01:12", "TRX-77291438", "Nour A.  \u2022\u2022\u2022\u2022 4821", "Pro plan \u00b7 1 month"),
    ("demo-receipt-2.png", "600.00 EGP", "13 Dec 2026, 22:04", "TRX-77290122", "Menna T.  \u2022\u2022\u2022\u2022 7710", "Starter plan \u00b7 1 month"),
    ("demo-receipt-3.png", "1,500.00 EGP", "12 Dec 2026, 19:38", "TRX-77288104", "Mostafa Z.  \u2022\u2022\u2022\u2022 3345", "Coach verification fee"),
    ("demo-receipt-4.png", "600.00 EGP", "09 Dec 2026, 15:22", "TRX-77283307", "Aya S.  \u2022\u2022\u2022\u2022 9081", "Coach verification fee"),
]

for name, *rest in VARIANTS:
    print(receipt(OUT / name, *rest))
