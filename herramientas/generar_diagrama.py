#!/usr/bin/env python3
"""Genera SVG y PNG del esquema. Requiere Pillow solo para exportar PNG."""
from html import escape
from pathlib import Path
import argparse
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
W, H = 1640, 1280
BG, INK, MUTED, TEAL, BORDER = '#f3f6fa', '#13263d', '#52657a', '#087e8b', '#d5dee8'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--font', default='/System/Library/Fonts/Supplemental/Arial.ttf')
    args = parser.parse_args()
    canvas = Image.new('RGB', (W, H), BG)
    draw = ImageDraw.Draw(canvas)
    svg = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
           f'<rect width="{W}" height="{H}" fill="{BG}"/>']

    def text(x, y, value, size=20, color=INK, bold=False):
        font_path = args.font
        candidate = Path(font_path).with_name('Arial Bold.ttf')
        if bold and candidate.exists():
            font_path = str(candidate)
        font = ImageFont.truetype(font_path, size)
        draw.text((x, y), value, font=font, fill=color, anchor='lt')
        weight = '700' if bold else '400'
        svg.append(f'<text x="{x}" y="{y + size * .83}" font-family="Arial, sans-serif" font-size="{size}" font-weight="{weight}" fill="{color}">{escape(value)}</text>')

    def rect(x, y, w, h, fill, stroke=None, radius=0):
        draw.rounded_rectangle((x,y,x+w,y+h), radius, fill=fill, outline=stroke, width=2)
        svg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{radius}" fill="{fill}" stroke="{stroke or fill}" stroke-width="2"/>')

    def line(points):
        draw.line(points, fill=TEAL, width=3)
        coords = ' '.join(f'{x},{y}' for x,y in points)
        svg.append(f'<polyline points="{coords}" fill="none" stroke="{TEAL}" stroke-width="3"/>')

    def table(x, y, w, title, rows):
        rect(x,y,w,80+32*len(rows),'#ffffff',BORDER,12)
        rect(x,y,w,54,INK,None,10)
        text(x+20,y+14,title,24,'#ffffff',True)
        for index, (key, label) in enumerate(rows):
            yy=y+72+index*32
            if key:
                text(x+14,yy,key,15,TEAL,True)
            text(x+77,yy,label,18)

    text(50,40,'ElectroTech',42,INK,True)
    text(50,99,'Modelo entidad-relación · SQL Server 2022 · Manuel Fernández',23,MUTED)
    rect(1240,44,350,45,'#e0f1f2',None,12)
    text(1260,56,'7 tablas · inventario global',21,TEAL,True)

    table(50,180,390,'Categorias',[
        ('PK','ID_Categoria  INT'),('UQ','Nombre  NVARCHAR(60)')])
    table(620,180,420,'Productos',[
        ('PK','ID_Producto  INT'),('UQ','SKU  VARCHAR(20)'),('', 'Nombre  NVARCHAR(100)'),
        ('','Precio  DECIMAL(12,2)'),('','Stock  INT'),('FK','ID_Categoria  INT')])
    table(1190,180,400,'AuditoriaPrecios',[
        ('PK','ID_Auditoria  INT'),('FK','ID_Producto  INT'),('','PrecioAnterior  DECIMAL(12,2)'),
        ('','PrecioNuevo  DECIMAL(12,2)'),('','FechaCambio  DATETIME2(0)'),('','Usuario  NVARCHAR(128)')])
    table(50,620,390,'Clientes',[
        ('PK','ID_Cliente  INT'),('','Nombre  NVARCHAR(100)'),('UQ','Email  NVARCHAR(150)'),
        ('','Telefono  NVARCHAR(25) *'),('','FechaRegistro  DATE')])
    table(620,620,420,'Pedidos',[
        ('PK','ID_Pedido  INT'),('','Fecha  DATETIME2(0)'),('FK','ID_Cliente  INT'),('FK','ID_Sucursal  INT')])
    table(1190,620,400,'DetallePedidos',[
        ('PK/FK','ID_Pedido  INT'),('PK/FK','ID_Producto  INT'),('','Cantidad  INT'),('','PrecioUnitario  DECIMAL(12,2)')])
    table(620,930,420,'Sucursales',[
        ('PK','ID_Sucursal  INT'),('UQ','Codigo  VARCHAR(10)'),('','Ciudad  NVARCHAR(60)'),('','Direccion  NVARCHAR(150)')])

    line([(440,263),(620,263)])
    text(455,232,'1',20,TEAL,True);text(557,232,'0..N',20,TEAL,True)
    text(477,278,'clasifica',16,MUTED)
    line([(1040,263),(1190,263)])
    text(1052,232,'1',20,TEAL,True);text(1131,232,'0..N',20,TEAL,True)
    text(1060,278,'audita',16,MUTED)
    line([(440,712),(620,712)])
    text(455,681,'1',20,TEAL,True);text(557,681,'0..N',20,TEAL,True)
    text(478,727,'realiza',16,MUTED)
    line([(1040,712),(1190,712)])
    text(1052,681,'1',20,TEAL,True);text(1131,681,'0..N',20,TEAL,True)
    text(1060,727,'contiene',16,MUTED)
    line([(1040,413),(1110,413),(1110,558),(1390,558),(1390,620)])
    text(1052,382,'1',20,TEAL,True);text(1404,582,'0..N',20,TEAL,True)
    text(1150,529,'aparece en',18,MUTED)
    line([(830,828),(830,930)])
    text(845,844,'0..N',20,TEAL,True);text(845,901,'1',20,TEAL,True)
    text(710,870,'registra',18,MUTED)

    rect(50,959,490,166,'#e0f1f2',None,12)
    text(72,978,'Relación N:M resuelta',23,TEAL,True)
    text(72,1018,'Pedidos ↔ Productos',22,INK,True)
    text(72,1056,'DetallePedidos usa una PK compuesta:',18)
    text(72,1086,'(ID_Pedido, ID_Producto).',18)
    text(1190,946,'PK  Clave primaria',19,MUTED)
    text(1190,984,'FK  Clave foránea',19,MUTED)
    text(1190,1022,'UQ  Valor único',19,MUTED)
    text(1190,1060,'*  Único campo que admite NULL',18,MUTED)
    text(50,1192,'1 = un padre obligatorio · 0..N = cero o varios hijos · Sin borrados en cascada',22,MUTED)
    text(50,1231,'Una cabecera puede existir sin líneas; la venta completa se registra dentro de una transacción.',19,MUTED)
    svg.append('</svg>')
    (ROOT/'docs'/'diagrama_er.svg').write_text('\n'.join(svg),encoding='utf-8')
    canvas.save(ROOT/'docs'/'diagrama_er.png')
    print('Generados docs/diagrama_er.svg y docs/diagrama_er.png')


if __name__ == '__main__':
    main()
