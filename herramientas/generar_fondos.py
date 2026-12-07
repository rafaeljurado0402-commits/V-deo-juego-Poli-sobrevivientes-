"""Genera los fondos 2D (vista desde arriba) de los lugares que no tienen
imagen dibujada a mano: malecón, calle, plaza del bucle, iglesia y
persecución.

Uso (desde la carpeta del proyecto):
    python herramientas/generar_fondos.py

Necesita Pillow (pip install pillow). Lee las texturas de
herramientas/texturas/ y escribe los PNG en assets/fondos/ y las
colisiones de cada mapa en herramientas/mapas.json.

Cada mapa se describe con rectángulos (x1, y1, x2, y2) en píxeles:
"casas" son bloques sólidos con techo de teja, "solidos" son muebles u
otros obstáculos. Las colisiones del juego salen de esos mismos datos,
así que el dibujo y lo que choca siempre coinciden.
"""

import json
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CARPETA_TEXTURAS = os.path.join(RAIZ, "herramientas", "texturas")
CARPETA_FONDOS = os.path.join(RAIZ, "assets", "fondos")
ARCHIVO_MAPAS = os.path.join(RAIZ, "herramientas", "mapas.json")
TAMANO_BALDOSA = 32

# Colores de fachada de Las Peñas (apagados por la noche).
FACHADAS = [(196, 170, 98), (120, 150, 170), (150, 170, 120), (190, 130, 120), (200, 190, 160), (150, 120, 160)]

_texturas = {}


def textura(nombre, tamano=TAMANO_BALDOSA):
    clave = (nombre, tamano)
    if clave not in _texturas:
        imagen = Image.open(os.path.join(CARPETA_TEXTURAS, nombre + ".png")).convert("RGB")
        _texturas[clave] = imagen.resize((tamano, tamano), Image.LANCZOS)
    return _texturas[clave]


def _multiplicar(imagen, color):
    r, g, b = imagen.split()
    r = r.point(lambda v: v * color[0] // 255)
    g = g.point(lambda v: v * color[1] // 255)
    b = b.point(lambda v: v * color[2] // 255)
    return Image.merge("RGB", (r, g, b))


def rellenar(lienzo, rect, nombre, color=(255, 255, 255), tamano=TAMANO_BALDOSA):
    x1, y1, x2, y2 = [int(v) for v in rect]
    if x2 <= x1 or y2 <= y1:
        return
    baldosa = _multiplicar(textura(nombre, tamano), color)
    zona = Image.new("RGB", (x2 - x1, y2 - y1))
    for y in range(0, y2 - y1, tamano):
        for x in range(0, x2 - x1, tamano):
            zona.paste(baldosa, (x, y))
    lienzo.paste(zona, (x1, y1))


def rect(dibujo, r, color, borde=None):
    dibujo.rectangle([r[0], r[1], r[2] - 1, r[3] - 1], fill=color, outline=borde)


class Mapa:
    """Un mapa: lienzo, máscara de lo transitable y lista de colisiones."""

    def __init__(self, nombre, ancho, alto, piso="tierra", color_piso=(90, 80, 70)):
        self.nombre = nombre
        self.ancho = ancho
        self.alto = alto
        self.lienzo = Image.new("RGB", (ancho, alto), (20, 18, 24))
        self.dibujo = ImageDraw.Draw(self.lienzo)
        rellenar(self.lienzo, (0, 0, ancho, alto), piso, color_piso)
        self.colisiones = []
        self.casas = []
        self.azar = random.Random(nombre)

    def solido(self, r):
        self.colisiones.append([int(v) for v in r])

    def casa(self, r, fachada_abajo=True, color=None):
        """Bloque de casas visto desde arriba: techo de teja y, si da a la
        calle por abajo, una franja de fachada con puertas y ventanas."""
        self.casas.append((r, fachada_abajo, color))
        self.solido(r)

    def _dibujar_casas(self):
        for r, fachada_abajo, color in self.casas:
            x1, y1, x2, y2 = r
            alto_fachada = 24 if fachada_abajo and (y2 - y1) > 60 else 0
            techo = (x1, y1, x2, y2 - alto_fachada)
            medio = (techo[1] + techo[3]) // 2
            if self.azar.random() < 0.4:
                # Techo de zinc corrugado (muy común en Las Peñas).
                tono = self.azar.choice([(150, 150, 158), (130, 135, 145), (160, 150, 140)])
                rellenar(self.lienzo, (x1, techo[1], x2, medio), "persiana", tono)
                rellenar(self.lienzo, (x1, medio, x2, techo[3]), "persiana", tuple(int(c * 0.75) for c in tono))
            else:
                tono = self.azar.choice([(200, 120, 100), (170, 105, 90), (185, 135, 110), (160, 90, 80)])
                rellenar(self.lienzo, (x1, techo[1], x2, medio), "teja", tono)
                rellenar(self.lienzo, (x1, medio, x2, techo[3]), "teja", tuple(int(c * 0.75) for c in tono))
            # Cumbrera, alguna chimenea o claraboya y aleros oscuros.
            rect(self.dibujo, (x1, medio - 2, x2, medio + 2), (60, 35, 30))
            if x2 - x1 > 90 and self.azar.random() < 0.6:
                cx = self.azar.randint(x1 + 20, x2 - 30)
                rect(self.dibujo, (cx, medio - 14, cx + 10, medio - 4), (70, 55, 50), (30, 20, 18))
            self.dibujo.rectangle([x1, y1, x2 - 1, techo[3] - 1], outline=(35, 22, 20), width=3)
            if alto_fachada:
                color_fachada = color or self.azar.choice(FACHADAS)
                fachada = (x1, y2 - alto_fachada, x2, y2)
                rellenar(self.lienzo, fachada, "yeso", color_fachada)
                rect(self.dibujo, (x1, fachada[1], x2, fachada[1] + 3), (40, 30, 28))
                # Puertas y ventanas a lo largo de la fachada.
                x = x1 + 14
                while x < x2 - 20:
                    if self.azar.random() < 0.35:
                        rect(self.dibujo, (x, y2 - 20, x + 14, y2), (70, 45, 32), (30, 20, 15))
                        rect(self.dibujo, (x + 10, y2 - 11, x + 12, y2 - 9), (200, 180, 120))
                        x += 28
                    else:
                        rect(self.dibujo, (x, y2 - 19, x + 12, y2 - 8), (35, 40, 60), (25, 18, 14))
                        for yy in range(y2 - 18, y2 - 8, 3):
                            self.dibujo.line([x + 1, yy, x + 10, yy], fill=(90, 80, 60))
                        x += 24
                rect(self.dibujo, (x1, y2 - 2, x2, y2), (30, 24, 22))

    def calle(self, r, nombre="adoquin", color=(150, 150, 160)):
        rellenar(self.lienzo, r, nombre, color)

    def vereda(self, r):
        rellenar(self.lienzo, r, "piedra", (170, 165, 155), 24)

    def arbol(self, cx, cy, radio, color=(70, 110, 60), tronco=True):
        if tronco:
            rect(self.dibujo, (cx - 4, cy - 2, cx + 4, cy + radio // 2), (60, 40, 28))
            self.solido((cx - 7, cy + radio // 2 - 8, cx + 7, cy + radio // 2))
        hojas = _multiplicar(textura("hojas", 64), color)
        mascara = Image.new("L", (radio * 2 + 8, radio * 2 + 8), 0)
        dm = ImageDraw.Draw(mascara)
        for _ in range(9):
            ox = self.azar.randint(-radio // 3, radio // 3)
            oy = self.azar.randint(-radio // 3, radio // 3)
            rr = self.azar.randint(radio * 2 // 3, radio)
            dm.ellipse([radio + 4 + ox - rr, radio + 4 + oy - rr, radio + 4 + ox + rr, radio + 4 + oy + rr], fill=255)
        hoja = Image.new("RGB", mascara.size)
        for y in range(0, mascara.size[1], 64):
            for x in range(0, mascara.size[0], 64):
                hoja.paste(hojas, (x, y))
        sombra = Image.new("RGB", mascara.size, (10, 12, 10))
        self.lienzo.paste(sombra, (cx - radio - 4 + 5, cy - radio * 2 + 6), mascara.filter(ImageFilter.GaussianBlur(3)))
        self.lienzo.paste(hoja, (cx - radio - 4, cy - radio * 2), mascara)

    def pozo(self, cx, cy, r=20):
        piedra = _multiplicar(textura("piedra", 24), (160, 155, 150))
        mascara = Image.new("L", (r * 2, r * 2), 0)
        ImageDraw.Draw(mascara).ellipse([0, 0, r * 2 - 1, r * 2 - 1], fill=255)
        anillo = Image.new("RGB", (r * 2, r * 2))
        for y in range(0, r * 2, 24):
            for x in range(0, r * 2, 24):
                anillo.paste(piedra, (x, y))
        self.lienzo.paste(anillo, (cx - r, cy - r), mascara)
        self.dibujo.ellipse([cx - r + 6, cy - r + 6, cx + r - 6, cy + r - 6], fill=(15, 25, 40), outline=(40, 35, 35))
        rect(self.dibujo, (cx - r - 2, cy - 3, cx - r + 2, cy + 3), (70, 50, 35))
        rect(self.dibujo, (cx + r - 2, cy - 3, cx + r + 2, cy + 3), (70, 50, 35))
        self.dibujo.line([cx - r, cy - 1, cx + r, cy - 1], fill=(90, 65, 45), width=2)
        self.solido((cx - r, cy - r, cx + r, cy + r))

    def terminar(self):
        self._dibujar_casas()
        imagen = self.lienzo
        # Tono de noche: más azul y un poco más oscuro.
        imagen = _multiplicar(imagen, (190, 195, 228))
        # Pixel art: se reduce a la mitad y se vuelve a agrandar sin suavizar.
        pequena = imagen.resize((self.ancho // 2, self.alto // 2), Image.BILINEAR)
        imagen = pequena.resize((self.ancho, self.alto), Image.NEAREST)
        os.makedirs(CARPETA_FONDOS, exist_ok=True)
        imagen.save(os.path.join(CARPETA_FONDOS, self.nombre + ".png"))
        return {"tamano": [self.ancho, self.alto], "colisiones": self.colisiones}


# ---------------------------------------------------------------- mapas

def malecon():
    """Cap. II: casas al norte, calle, malecón de madera y el río Guayas."""
    m = Mapa("malecon", 1280, 360, "adoquin", (150, 150, 160))
    m.vereda((0, 150, 1280, 164))
    m.calle((0, 164, 1280, 262))
    rellenar(m.lienzo, (0, 262, 1280, 300), "madera", (170, 140, 110))
    # Río con reflejos.
    rect(m.dibujo, (0, 300, 1280, 360), (25, 50, 75))
    for _ in range(140):
        x = m.azar.randint(0, 1270)
        y = m.azar.randint(306, 356)
        m.dibujo.line([x, y, x + m.azar.randint(6, 18), y], fill=(60, 95, 120))
    # Baranda del malecón.
    rect(m.dibujo, (0, 294, 1280, 299), (70, 48, 32))
    for x in range(8, 1280, 32):
        rect(m.dibujo, (x, 290, x + 5, 302), (55, 36, 24))
    m.solido((0, 294, 1280, 360))
    for x1, x2 in [(0, 190), (196, 396), (402, 602), (608, 808), (814, 1014)]:
        m.casa((x1, 0, x2, 150))
    m.casa((1020, 0, 1280, 150), color=(150, 95, 70))
    # Puerta iluminada de la cantina y su letrero.
    rect(m.dibujo, (1136, 124, 1164, 150), (230, 170, 80), (40, 25, 15))
    rect(m.dibujo, (1118, 106, 1182, 120), (60, 38, 25), (25, 15, 10))
    rect(m.dibujo, (1145, 108, 1150, 118), (60, 120, 70))
    rect(m.dibujo, (1152, 108, 1157, 118), (140, 90, 40))
    # Bordes del mapa.
    m.solido((-20, 0, 0, 360))
    m.solido((1280, 0, 1300, 360))
    return m


def calle():
    """Cap. III: una calle larga y desierta, casas a los dos lados."""
    m = Mapa("calle", 1920, 360, "adoquin", (140, 140, 150))
    m.calle((0, 140, 1920, 250))
    m.vereda((0, 128, 1920, 140))
    m.vereda((0, 250, 1920, 262))
    x = 0
    while x < 1920:
        ancho = m.azar.randint(180, 280)
        m.casa((x, 0, min(x + ancho, 1920), 128))
        x += ancho + 8
    x = -40
    while x < 1920:
        ancho = m.azar.randint(180, 280)
        m.casa((max(x, 0), 262, min(x + ancho, 1920), 360), fachada_abajo=False)
        x += ancho + 8
    # Callejones oscuros entre casas.
    m.solido((0, 0, 1920, 128))
    m.solido((0, 262, 1920, 360))
    m.solido((-20, 0, 0, 360))
    m.solido((1920, 0, 1940, 360))
    return m


def plaza():
    """Cap. IV: plaza con tres salidas (norte, oeste, este) y la calle
    del sur por donde llega Aurelio."""
    m = Mapa("plaza", 800, 600, "adoquin", (135, 135, 145))
    rellenar(m.lienzo, (250, 180, 550, 440), "piedra", (165, 160, 150), 32)
    # Un dibujo en el piso de la plaza.
    m.dibujo.ellipse([360, 270, 440, 350], outline=(110, 105, 100), width=3)
    m.dibujo.ellipse([385, 295, 415, 325], outline=(110, 105, 100), width=2)
    bloques = [(0, 0, 350, 180), (0, 180, 250, 265), (450, 0, 800, 180), (550, 180, 800, 265),
               (0, 355, 250, 600), (250, 440, 350, 600), (550, 355, 800, 600), (450, 440, 550, 600)]
    for b in bloques:
        abajo = b[3] in (180, 265, 600) and b[3] != 600
        m.casa(b, fachada_abajo=abajo)
    m.solido((0, -20, 800, 0))
    m.solido((-20, 0, 0, 600))
    m.solido((800, 0, 820, 600))
    m.solido((0, 600, 800, 620))
    return m


def iglesia():
    """Cap. V: nave de la iglesia y el patio con el pozo."""
    m = Mapa("iglesia", 900, 560, "tierra", (60, 55, 50))
    piedra = (150, 145, 140)
    # Nave.
    rellenar(m.lienzo, (40, 20, 500, 540), "piedra", piedra, 32)
    rellenar(m.lienzo, (54, 34, 486, 526), "madera", (150, 120, 95), 32)
    rect(m.dibujo, (250, 100, 290, 526), (110, 35, 35))  # alfombra roja
    # Patio.
    rellenar(m.lienzo, (500, 120, 880, 540), "piedra", piedra, 32)
    rellenar(m.lienzo, (500, 134, 866, 526), "tierra", (110, 105, 80), 32)
    for _ in range(60):
        x = m.azar.randint(510, 860)
        y = m.azar.randint(140, 520)
        m.dibujo.line([x, y, x + 2, y - 4], fill=(70, 95, 55))
    # Puertas: principal (abajo) y lateral hacia el patio.
    rect(m.dibujo, (250, 526, 290, 540), (80, 50, 32), (30, 20, 14))
    rect(m.dibujo, (486, 440, 500, 480), (110, 90, 70))
    # Muros (colisiones), dejando la puerta lateral abierta.
    m.solido((40, 20, 500, 34))           # muro norte de la nave
    m.solido((40, 20, 54, 540))           # muro oeste
    m.solido((40, 526, 250, 540))         # muro sur, izquierda de la puerta
    m.solido((290, 526, 500, 540))        # muro sur, derecha
    m.solido((250, 540, 290, 560))        # afuera de la puerta principal
    m.solido((486, 20, 500, 440))         # muro este, arriba de la puerta lateral
    m.solido((486, 480, 500, 540))        # muro este, abajo
    m.solido((500, 120, 880, 134))        # patio norte
    m.solido((866, 120, 880, 540))        # patio este
    m.solido((500, 526, 880, 540))        # patio sur
    # Ventanas de colores en el muro norte.
    for x in (90, 160, 380, 440):
        rect(m.dibujo, (x, 22, x + 22, 32), (60, 40, 90), (20, 15, 25))
        rect(m.dibujo, (x + 10, 22, x + 12, 32), (25, 20, 30))
    # Altar con mantel blanco.
    rect(m.dibujo, (200, 40, 340, 92), (175, 170, 160), (70, 65, 60))
    rect(m.dibujo, (210, 46, 330, 70), (225, 220, 205))
    m.solido((200, 40, 340, 92))
    # Atril del libro y mesita del rosario.
    rect(m.dibujo, (98, 85, 122, 105), (90, 60, 40), (40, 25, 15))
    m.solido((98, 85, 122, 105))
    rect(m.dibujo, (148, 70, 172, 90), (90, 60, 40), (40, 25, 15))
    m.solido((148, 70, 172, 90))
    # Pila de agua bendita.
    m.dibujo.ellipse([386, 81, 414, 109], fill=(150, 145, 140), outline=(70, 65, 60))
    m.dibujo.ellipse([392, 87, 408, 103], fill=(40, 45, 55))
    m.solido((386, 81, 414, 109))
    # Bancas.
    for y in (160, 210, 260, 310, 360, 410):
        for x1, x2 in ((80, 230), (310, 460)):
            rect(m.dibujo, (x1 + 3, y + 4, x2 + 3, y + 20), (25, 18, 14))
            rect(m.dibujo, (x1, y, x2, y + 16), (115, 80, 55), (50, 32, 22))
            rect(m.dibujo, (x1, y, x2, y + 4), (140, 100, 70))
            m.solido((x1, y, x2, y + 16))
    # Patio: pozo y un árbol.
    m.pozo(760, 250, 22)
    m.arbol(820, 470, 34, (55, 85, 50))
    # Velas pintadas en candeleros (la luz la ponen los nodos Vela).
    for x, y in ((66, 150), (474, 150), (66, 300), (474, 300), (66, 450), (474, 450), (215, 48), (325, 48)):
        rect(m.dibujo, (x - 4, y - 1, x + 4, y + 2), (110, 90, 60))
    return m


def persecucion():
    """Cap. VI: callejones que suben, doblan y bajan hasta el almendro."""
    m = Mapa("persecucion", 1400, 1200, "adoquin", (140, 140, 150))
    transitables = [(102, 152, 198, 1200), (102, 152, 798, 248), (702, 152, 798, 1048),
                    (702, 952, 1300, 1048), (1200, 900, 1400, 1100)]
    bloqueados = [(0, 0, 1400, 152), (0, 152, 102, 1200), (198, 248, 702, 1200),
                  (798, 152, 1400, 900), (798, 900, 1200, 952), (798, 1048, 1200, 1200),
                  (1200, 1100, 1400, 1200), (702, 1048, 798, 1200)]
    # Los bloques grandes se parten en manzanas con callejones oscuros.
    for b in bloqueados:
        x1, y1, x2, y2 = b
        y = y1
        while y < y2:
            alto = min(m.azar.randint(120, 200), y2 - y)
            x = x1
            while x < x2:
                ancho = min(m.azar.randint(140, 240), x2 - x)
                abajo_libre = any(t[0] <= x + ancho / 2 <= t[2] and t[1] <= y + alto + 4 <= t[3] for t in transitables)
                m.casa((x, y, x + ancho, y + alto), fachada_abajo=abajo_libre)
                x += ancho
            y += alto
    m.colisiones = [list(b) for b in bloqueados]
    for r in transitables:
        rellenar(m.lienzo, r, "adoquin", (140, 140, 150))
    # Charcos.
    for _ in range(25):
        t = m.azar.choice(transitables)
        x = m.azar.randint(t[0] + 10, t[2] - 30)
        y = m.azar.randint(t[1] + 10, t[3] - 20)
        m.dibujo.ellipse([x, y, x + m.azar.randint(14, 30), y + m.azar.randint(6, 12)], fill=(45, 55, 70))
    # El almendro viejo: enorme, torcido, oscuro.
    m.arbol(1320, 1010, 70, (60, 70, 55))
    for i in range(7):
        angulo = i / 7 * math.tau
        m.dibujo.line([1320, 1000, 1320 + math.cos(angulo) * 60, 1000 + math.sin(angulo) * 45], fill=(40, 28, 20), width=3)
    m.solido((1305, 990, 1335, 1020))
    m.solido((0, 1200, 1400, 1220))
    m.solido((1400, 0, 1420, 1200))
    return m


def main():
    mapas = {}
    for funcion in (malecon, calle, plaza, iglesia, persecucion):
        mapa = funcion()
        mapas[mapa.nombre] = mapa.terminar()
        print("Listo:", mapa.nombre, mapa.ancho, "x", mapa.alto)
    with open(ARCHIVO_MAPAS, "w", encoding="utf-8") as archivo:
        json.dump(mapas, archivo, indent=1)


if __name__ == "__main__":
    main()
