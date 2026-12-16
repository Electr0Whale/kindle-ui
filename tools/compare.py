"""Compare native PW5 QMP frames. Rectangles are half-open in panel pixels."""
from pathlib import Path
import argparse
import json
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
REGIONS = {
    'status': (0, 0, 1236, 90),
    'wifi': (1020, 25, 1061, 73),
    'battery_outline': (1149, 35, 1208, 68),
    'search_outline_top': (36, 108, 1013, 133),
    'search_icon': (90, 138, 133, 179),
    'search_label': (160, 133, 500, 188),
    'more': (1155, 124, 1200, 194),
    'filter': (32, 256, 81, 305),
    'sort': (1147, 250, 1213, 312),
    'upper_rule': (0, 342, 1236, 346),
    'books': (0, 346, 1121, 1537),
    'scroll': (1121, 346, 1236, 1537),
    'lower_rule': (0, 1537, 1236, 1542),
    'library_label': (860, 1550, 1010, 1630),
    'full': (0, 0, 1236, 1648),
}
MASKS = [(0, 0, 277, 90), (1062, 26, 1148, 81), (1156, 43, 1193, 60)]

def frame(path):
    with Image.open(path) as im:
        if im.size != (1236, 1648):
            raise ValueError(f'{path} has unexpected size {im.size}')
        return np.asarray(im.convert('L'), dtype=np.int16)

def bounds(a):
    ys, xs = np.where(a < 220)
    if len(xs):
        return [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]

def compare(name, reference, plugin, output):
    native = frame(reference / (name+'.png'))
    actual = frame(plugin / (name+'.png'))
    diff = np.abs(native-actual)
    include = np.ones_like(diff, dtype=bool)
    for x, y, x2, y2 in MASKS:
        include[y:y2, x:x2] = False
    result = {}
    for key, (x, y, x2, y2) in REGIONS.items():
        rect = np.s_[y:y2, x:x2]
        values = diff[rect][include[rect]]
        result[key] = dict(changed=int(np.count_nonzero(values)), pixels=int(values.size),
                           mae=round(float(values.mean()), 4),
                           expected_bounds=bounds(native[rect]), actual_bounds=bounds(actual[rect]))
    diff[~include] = 0
    Image.fromarray(diff.astype('uint8')).save(output/(name+'.png'))
    return result

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('screens', nargs='*')
    for key in ('reference', 'plugin', 'diff'):
        parser.add_argument('--'+key, type=Path, default=ROOT/key)
    args = parser.parse_args()
    args.diff.mkdir(exist_ok=True, parents=True)
    names = args.screens or sorted(p.stem for p in args.reference.glob('*.png')
                                   if (args.plugin/p.name).is_file())
    if not names:
        parser.error('No matching screen names')
    results = {}
    for name in names:
        results[name] = compare(name, args.reference, args.plugin, args.diff)
        print(name, results[name]['full'])
    (args.diff/'stats.json').write_text(json.dumps(results, indent=2) + '\n', encoding='utf8')
