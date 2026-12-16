"""Generate native size assets for both KOReader and the design reference."""
from pathlib import Path
import cairosvg

out = Path(__file__).resolve().parents[1] / 'kindleui.koplugin/assets/icons'
out.mkdir(exist_ok=True, parents=True)

def icon(name, w, h, geometry, stroke=4):
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">
<g stroke="black" stroke-width="{stroke}" fill="none" stroke-linejoin="round" stroke-linecap="round">
{geometry}
</g></svg>'''
    (out / (name + '.svg')).write_text(svg, encoding='utf8')
    cairosvg.svg2png(bytestring=svg.encode(), write_to=str(out / (name + '.png')),
                     background_color=None)

icon('search', 37, 37, '<circle cx="14.8" cy="14.8" r="12.5"/><path d="M24 24L34.5 34.5"/>')
icon('filter', 33, 33, '<path d="M2 7H31M2 26H31"/><g fill="white"><circle cx="12" cy="7" r="4"/><circle cx="22" cy="26" r="4"/></g>', 3)
icon('sort', 37, 33, '<path d="M9 30V2L2 10M9 2L16 10M28 3V31L21 23M28 31L35 23"/>')
icon('more', 7, 33, ''.join(f'<circle cx="3.5" cy="{y}" r="3.5" fill="black"/>' for y in (3.5,16.5,29.5)), 0)
icon('wifi', 34, 26, '<path d="M2 6Q17 -2 32 6M7 12Q17 6 27 12"/><path d="M11 18Q17 14 23 18L17 25Z" fill="black" stroke="none"/>')
icon('offline', 34, 32, '<path d="M2 8Q17 0 32 8M7 15Q17 9 27 15M15 22H19M3 2L31 30"/>')
icon('battery', 57, 29, '<rect x="2" y="2" width="46" height="25"/><path d="M51 10H55V19H51Z" fill="black"/>')
icon('back', 37, 37, '<path d="M17 3L2 18.5L17 34M3 18.5H35"/>')
icon('down', 126, 19, '<path d="M4 4L63 15L122 4"/>', 7)
icon('grid', 36, 36, ''.join(f'<rect x="{x}" y="{y}" width="15" height="15" fill="black"/>' for x in (0,21) for y in (0,21)), 0)
icon('list', 38, 34, '<path d="M2 4H4M13 4H36M2 17H4M13 17H36M2 30H4M13 30H36"/>')
icon('clear', 32, 32, '<path d="M2 2L30 30M30 2L2 30"/>')
icon('searchbar', 977, 101, '<rect x="1" y="1" width="975" height="99" rx="49.5"/>', 2)
for name, y in [('up', 0), ('next', 22)]:
    for suffix, color in [('', 'black'), ('-off', '#c0c0c0')]:
        icon(name + suffix, 36, 22, f'<path d="M0 {22-y}L18 {y}L36 {22-y}Z" fill="{color}"/>', 0)
for name, size in [('downloaded', 50), ('smallcheck', 37)]:
    icon(name, size, size, f'<g transform="scale({size/50})"><circle cx="25" cy="25" r="24" fill="black" stroke="none"/><path d="M14 24L22 32L36 18" stroke="white"/></g>')
icon('actions', 15, 50, ''.join(f'<circle cx="7.5" cy="{y}" r="6" fill="white"/>' for y in (7,25,43)), 2)
icon('new', 144, 144, '<path d="M0 0H58L144 86V144Z" fill="black" stroke="none"/><text transform="translate(75 43) rotate(45)" font-size="24" font-family="STHeiti" fill="white" stroke="none">新</text>', 0)

# Convert the measured luminance profiles to pixel-aligned vector paths.
# Only invariant control shapes are sampled. Labels and values stay live in Lua.
from PIL import Image
from itertools import groupby

reference = out.parents[2] / 'reference'
panel = Image.open(reference / 'grid.png').convert('L')
rows = Image.open(reference / 'list.png').convert('L')

def measured(name, image, x, y, w, h, blank=()):
    paths = {}
    for j in range(h):
        def sample(i):
            if any(a <= i < c and b <= j < d for a,b,c,d in blank):
                return 240
            return image.getpixel((x+i, y+j))
        at = 0
        for shade, run in groupby(map(sample, range(w))):
            width = len(list(run))
            if shade != 240:
                paths.setdefault(shade, []).append(f'M{at} {j}h{width}v1h-{width}Z')
            at += width
    body = ''.join(f'<path fill="rgb({s},{s},{s})" d="{"".join(d)}"/>'
                   for s,d in sorted(paths.items()))
    icon(name, w, h, body, 0)

measured('search', panel, 93, 140, 37, 37)
measured('searchbar', panel, 36, 108, 977, 101, [(50,10,925,91)])
measured('more', panel, 1175, 142, 7, 33)
measured('filter', panel, 41, 263, 33, 33)
measured('sort', panel, 1160, 263, 37, 33)
measured('wifi', panel, 1025, 37, 34, 26)
measured('battery', panel, 1150, 37, 57, 29, [(6,6,43,23)])
measured('down', panel, 552, 25, 126, 19)
measured('book', panel, 72, 398, 45, 53)
measured('smallbook', rows, 86, 455, 35, 41)
measured('smallcheck', rows, 1062, 486, 37, 37)
measured('up-off', panel, 1160, 384, 37, 24)
measured('next', panel, 1160, 1470, 37, 24)
measured('capsule', panel, 108, 236, 212, 86, [(25,12,190,72)])
measured('clear', panel, 253, 263, 33, 33)

# The header of each sheet uses an 8 px repeating pattern on the PW5.
shade = Image.new('RGBA', (1236, 1069))
shade.putdata([(0, 0, 0, 255 if ((x//4) ^ (y//4)) & 1 else 0)
               for y in range(1069) for x in range(1236)])
shade.save(out/'shade.png')

