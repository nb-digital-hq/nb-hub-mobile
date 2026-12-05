#!/usr/bin/env python3
"""Genera los íconos de lanzamiento de NB Hub con rsvg-convert y Pillow."""
import io
import os
import re
import subprocess

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SVG = os.path.join(ROOT, 'docs/assets/branding/NB_Hub.svg')
RES = os.path.join(ROOT, 'android/app/src/main/res')
IOS = os.path.join(ROOT, 'ios/Runner/Assets.xcassets/AppIcon.appiconset')

DENSIDADES = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0,
              'xxxhdpi': 4.0}

CIRCLE_RE = re.compile(r'<circle\b[^>]*/>')
FILL_RE = re.compile(r'fill="(#[0-9A-Fa-f]{6})"')


def leer_svg():
    with open(SVG, encoding='utf-8') as fh:
        svg = fh.read()
    circulo = CIRCLE_RE.search(svg)
    assert circulo, 'el SVG debe tener un <circle> de fondo'
    fondo = FILL_RE.search(circulo.group(0)).group(1)
    radio = float(re.search(r'\br="([\d.]+)"', circulo.group(0)).group(1))
    lado = float(re.search(r'viewBox="0 0 ([\d.]+)', svg).group(1))
    return svg, circulo.group(0), fondo, radio, lado


def render(svg, px):
    """Rasteriza [svg] (texto) a un PIL.Image RGBA de px×px."""
    out = subprocess.run(
        ['rsvg-convert', '-w', str(px), '-h', str(px), '-f', 'png'],
        input=svg.encode('utf-8'), stdout=subprocess.PIPE, check=True).stdout
    return Image.open(io.BytesIO(out)).convert('RGBA')


def guardar(img, *ruta):
    destino = os.path.join(*ruta)
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    img.save(destino, optimize=True)


def main():
    svg, circulo, fondo, radio, lado = leer_svg()
    for dens, k in DENSIDADES.items():
        guardar(render(svg, round(48 * k)), RES, f'mipmap-{dens}',
                'ic_launcher.png')

    # ── Ícono adaptativo: solo la figura sobre el color de fondo del SVG ────
    # El lienzo adaptativo mide 108dp y la máscara visible 72dp: el círculo del
    # SVG se hace coincidir con esa máscara, así la figura queda exactamente
    # como en el logo sea cual sea la forma del lanzador.
    figura = svg.replace(circulo, '')
    escala = 72.0 / 108.0 * (lado / (2 * radio))
    for dens, k in DENSIDADES.items():
        lienzo = round(108 * k)
        tam = round(lienzo * escala)
        img = Image.new('RGBA', (lienzo, lienzo), (0, 0, 0, 0))
        img.alpha_composite(render(figura, tam),
                            ((lienzo - tam) // 2, (lienzo - tam) // 2))
        guardar(img, RES, f'drawable-{dens}', 'ic_launcher_foreground.png')
    with open(os.path.join(RES, 'values/colors.xml'), 'w',
              encoding='utf-8') as fh:
        fh.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
                 f'    <color name="ic_launcher_background">{fondo}</color>\n'
                 '</resources>\n')

    # ── iOS: cuadrado opaco (sin alfa), fondo a sangre ─────────────────────
    if os.path.isdir(IOS):
        cuadrado = svg.replace(
            circulo,
            f'<rect width="{lado:g}" height="{lado:g}" fill="{fondo}"/>')
        for f in sorted(os.listdir(IOS)):
            if f.endswith('.png'):
                ruta = os.path.join(IOS, f)
                with Image.open(ruta) as previo:
                    px = previo.size[0]
                render(cuadrado, px).convert('RGB').save(ruta, optimize=True)


if __name__ == '__main__':
    main()
