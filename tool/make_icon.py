"""Genera el ícono de la app: un reloj a las 10:10 con su correa, dorado sobre
negro (estilo de la app).

Salida (assets/icon/):
  icon.png             1024 px, fondo negro, sin transparencia (iOS y Android clásico)
  icon_foreground.png  capa frontal del ícono adaptable de Android (fondo transparente)
  icon_monochrome.png  silueta blanca para los íconos temáticos de Android 13+
assets/brand/logo.png  el mismo reloj dorado con fondo transparente, para las pantallas

Uso:  python tool/make_icon.py   y luego   dart run flutter_launcher_icons
"""

import math
import pathlib

from PIL import Image, ImageDraw

SIZE = 1024
SS = 4  # sobremuestreo para bordes suaves
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "icon"

BG_TOP = (30, 29, 32)
BG_BOTTOM = (6, 6, 7)
FACE = (14, 14, 16)
CREAM = (212, 175, 106)  # dorado de la app (#D4AF6A)
MINT = (235, 211, 160)  # dorado claro del centro (#EBD3A0)


def _gradient(size):
    """Negro en diagonal: un poco más claro arriba a la izquierda."""
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM))
    return img


def _draw_watch(draw, scale, mono):
    """Dibuja el reloj centrado. `scale` encoge el dibujo (capa adaptable)."""
    k = SS * scale
    c = SIZE * SS / 2

    def p(x, y):  # coordenadas de diseño (0..1024, centro 512) a lienzo
        return (c + (x - 512) * k, c + (y - 512) * k)

    ink = (255, 255, 255, 255) if mono else CREAM + (255,)
    hole = (0, 0, 0, 0) if mono else FACE + (255,)
    face = (0, 0, 0, 0) if mono else FACE + (255,)
    accent = (255, 255, 255, 255) if mono else MINT + (255,)

    def circle(x, y, r, fill):
        x0, y0 = p(x - r, y - r)
        x1, y1 = p(x + r, y + r)
        draw.ellipse([x0, y0, x1, y1], fill=fill)

    def line(x0, y0, x1, y1, w, fill):
        draw.line([p(x0, y0), p(x1, y1)], fill=fill, width=round(w * k))
        circle(x0, y0, w / 2, fill)
        circle(x1, y1, w / 2, fill)

    # Correas: se angostan hacia los extremos y salen del cuadro.
    draw.polygon([p(362, 340), p(662, 340), p(636, -200), p(388, -200)], fill=ink)
    draw.polygon([p(362, 684), p(662, 684), p(636, 1224), p(388, 1224)], fill=ink)
    # Hoyitos de la hebilla en la correa de abajo.
    for y in (800, 868, 936):
        circle(512, y, 17, hole)

    # Caja, corona y carátula.
    circle(512, 512, 236, ink)
    x0, y0 = p(736, 484)
    x1, y1 = p(782, 540)
    draw.rounded_rectangle([x0, y0, x1, y1], radius=12 * k, fill=ink)
    circle(512, 512, 194, face)

    # Índices: cuatro marcas largas y ocho puntos.
    for i in range(12):
        a = math.radians(i * 30)
        if i % 3 == 0:
            line(512 + 150 * math.sin(a), 512 - 150 * math.cos(a), 512 + 172 * math.sin(a), 512 - 172 * math.cos(a), 16, ink)
        else:
            circle(512 + 164 * math.sin(a), 512 - 164 * math.cos(a), 7, ink)

    # Manecillas a las 10:10.
    hour = math.radians(-60 + 5)  # un poco después de las 10
    minute = math.radians(60)
    line(512, 512, 512 + 96 * math.sin(hour), 512 - 96 * math.cos(hour), 24, ink)
    line(512, 512, 512 + 140 * math.sin(minute), 512 - 140 * math.cos(minute), 17, ink)
    circle(512, 512, 22, accent)


def _render(background, scale, mono=False):
    big = SIZE * SS
    if background:
        img = _gradient(SIZE).resize((big, big)).convert("RGBA")
    else:
        img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    _draw_watch(ImageDraw.Draw(img), scale, mono)
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def _logo():
    """Reloj dorado para las pantallas: la carátula queda del negro de la app."""
    img = _render(False, 0.86)
    box = img.getbbox()
    img = img.crop(box)
    # Las correas se desvanecen hacia los extremos en lugar de cortarse.
    w, h = img.size
    fade = Image.new("L", (1, h))
    edge = round(h * 0.2)
    for y in range(h):
        d = min(y, h - 1 - y)
        fade.putpixel((0, y), 255 if d >= edge else round(255 * (d / edge) ** 1.6))
    alpha = Image.composite(img.getchannel("A"), Image.new("L", (w, h), 0), fade.resize((w, h)))
    img.putalpha(alpha)
    return img.resize((round(w / 2), round(h / 2)), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    _render(True, 0.86).convert("RGB").save(OUT / "icon.png")
    # flutter_launcher_icons ya deja un margen de 16 % alrededor de la capa
    # adaptable (queda del tamaño de la zona visible), así que se dibuja igual
    # que el ícono normal y el reloj cae dentro de la zona segura.
    _render(False, 0.86).save(OUT / "icon_foreground.png")
    _render(False, 0.86, mono=True).save(OUT / "icon_monochrome.png")
    brand = OUT.parent / "brand"
    brand.mkdir(parents=True, exist_ok=True)
    _logo().save(brand / "logo.png")
    print("Íconos en", OUT, "y logotipo en", brand)


if __name__ == "__main__":
    main()
