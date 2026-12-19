# SPDX-License-Identifier: CC0-1.0
"""Every blending mode compared with TVPaint's renders (corpus/data/14_modes_fusion).

One file, two layers holding every pair of 31 colours, opaque and semi-transparent: the
mode and the opacity of the top layer are patched in the file for each case (as TVPaint
saves them). C and Python must also give identical images, with the project background
and with a transparent one.

    python tests/check_blend.py
"""
import os
import shutil
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image

from _common import CORPUS, run

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'python'))
import opentvp_info as ti  # noqa: E402

DIR = os.path.join(CORPUS, 'data', '14_modes_fusion')
MAX_ERROR, MEAN_ERROR = 4, 0.6     # levels out of 255


def load(path):
    return np.asarray(Image.open(path).convert('RGBA')).astype(int)


def case(args):
    data, at, code, mode, opacity, tmp = args
    d = bytearray(data)
    d[at + 60:at + 64] = code.to_bytes(4, 'big')
    d[at + 19] = opacity * 255 // 100
    name = f'{mode}_{opacity}'
    tv = os.path.join(tmp, name + '.tvpp')
    with open(tv, 'wb') as f:
        f.write(d)
    img = {}
    for impl in ('c', 'python'):
        for bg in ('project', 'transparent'):
            out = os.path.join(tmp, f'{name}_{impl}_{bg}')
            run(impl, tv, out, '--prefix', 'x', '--bg', bg)
            img[impl, bg] = load(os.path.join(out, 'x_0000.png'))
    ref = load(os.path.join(DIR, f'render_{name}.png'))
    # Copy leaves holes in the project background, in a premultiplied PNG: filled with the white background
    ref = np.minimum(ref[..., :3] + 255 - ref[..., 3:4], 255)
    e = np.abs(img['c', 'project'][..., :3] - ref)
    same = [int((img['c', bg] != img['python', bg]).any(-1).sum()) for bg in ('project', 'transparent')]
    return name, e.mean(), int(e.max()), same


def main():
    with open(os.path.join(DIR, 'M01_modes.tvpp'), 'rb') as f:
        data = f.read()
    at = data.index(b'LRHD') + 8
    assert data.count(b'LRHD') == 3
    tmp = tempfile.mkdtemp(prefix='opentvp_blend_')
    jobs = [(data, at, code, mode, op, tmp) for code, mode in sorted(ti.BLEND_MODES.items()) for op in (100, 50)]
    bad = 0
    with ThreadPoolExecutor(4) as ex:
        for name, mean, mx, same in ex.map(case, jobs):
            ok = mx <= MAX_ERROR and mean <= MEAN_ERROR and not any(same)
            bad += not ok
            print(f"{name:18} vs TVPaint: mean {mean:5.2f}  max {mx:3}   C/Python differing pixels: "
                  f"{same[0]} / {same[1]} (transparent)  {'OK' if ok else 'FAILED'}")
    shutil.rmtree(tmp, True)
    print(f"\n[blend] {len(jobs)} cases, {bad} failed")
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
