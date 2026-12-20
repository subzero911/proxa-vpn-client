#!/usr/bin/env python3
"""Генерирует исходники иконки приложения: символ питания на тёмном фоне.

Запуск: python3 tool/generate_icons.py
Результат: assets/icon/icon.png, icon_foreground.png, icon_monochrome.png
"""
import math
import os

from PIL import Image, ImageDraw

GREEN = (0, 230, 118, 255)   # неоновый зелёный темы приложения
DARK = (11, 13, 12, 255)     # фон темы приложения
BLACK = (0, 0, 0, 255)       # для монохромной иконки Android 13+
SS = 4                       # множитель суперсемплинга для сглаживания

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "icon")


def render(size, cx, cy, r, w, bar_top, bar_bottom, bg, fg, path):
    """Рисует символ питания: дуга с разрывом сверху и вертикальная черта."""
    img = Image.new("RGBA", (size * SS, size * SS), bg if bg else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    x0 = (cx - r) * SS
    y0 = (cy - r) * SS
    x1 = (cx + r) * SS
    y1 = (cy + r) * SS
    width = int(round(w * SS))

    # В PIL углы отсчитываются от оси X по часовой стрелке (ось Y вниз),
    # вершина окружности соответствует -90°. Разрыв дуги ±27° от вершины.
    gap = 27
    start_deg = -90 + gap      # -63°, правый конец разрыва
    end_deg = -90 - gap + 360  # 243°, левый конец разрыва

    # Штрих PIL ложится внутрь от радиуса r, поэтому осевая линия дуги
    # проходит по радиусу r - w/2. Дугу обрезаем на половину толщины,
    # а на срез ставим круглые крышки: концы скруглены, но не выпирают.
    rc_center = r - w / 2
    trim = math.degrees((w / 2) / rc_center)
    arc_start = start_deg + trim
    arc_end = end_deg - trim
    d.arc([x0, y0, x1, y1], arc_start, arc_end, width=width, fill=fg)

    def cap(angle_deg):
        a = math.radians(angle_deg)
        px = (cx + rc_center * math.cos(a)) * SS
        py = (cy + rc_center * math.sin(a)) * SS
        rc = w / 2 * SS
        d.ellipse([(px - rc, py - rc), (px + rc, py + rc)], fill=fg)

    cap(arc_start)
    cap(arc_end)

    # Вертикальная черта со скруглёнными концами.
    hw = w / 2 * SS
    d.rounded_rectangle(
        [(cx * SS - hw, bar_top * SS), (cx * SS + hw, bar_bottom * SS)],
        radius=hw,
        fill=fg,
    )

    img = img.resize((size, size), Image.LANCZOS)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("written:", os.path.relpath(path))


def main():
    size = 1024
    cx = size / 2

    # Полная иконка: символ крупно, на непрозрачном фоне (iOS, legacy Android).
    render(
        size, cx, cy=572, r=296, w=104,
        bar_top=196, bar_bottom=572,
        bg=DARK, fg=GREEN,
        path=os.path.join(OUT_DIR, "icon.png"),
    )

    # Передний план адаптивной иконки: прозрачный фон, символ в safe zone.
    # Гарантированно видимы центральные ~66% холста (круг радиуса ~338),
    # поэтому весь символ умещаем в этот круг.
    render(
        size, cx, cy=548, r=240, w=84,
        bar_top=240, bar_bottom=548,
        bg=None, fg=GREEN,
        path=os.path.join(OUT_DIR, "icon_foreground.png"),
    )

    # Монохромный силуэт для тематических иконок Android 13+.
    render(
        size, cx, cy=548, r=240, w=84,
        bar_top=240, bar_bottom=548,
        bg=None, fg=BLACK,
        path=os.path.join(OUT_DIR, "icon_monochrome.png"),
    )


if __name__ == "__main__":
    main()
