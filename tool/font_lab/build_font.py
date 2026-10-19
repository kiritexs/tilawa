"""Build "Tilawa Hafs": the Huda font (KFGQPC Uthmanic Hafs v0.09) with
its rendering defects fixed. See documents/fonts/01-huda-font-plan.md.

    python tool/font_lab/build_font.py [--waqf-scale 1.25] [--install]

Reads the original, tool/font_lab/sources/KFGQPC-Hafs-v09.otf, and writes
tool/font_lab/build/Tilawa-Hafs.otf, which the font lab renders as the
`candidate` variant. Once it looks right there, --install also copies it
to assets/fonts/Tilawa-Hafs.otf, the font the app ships. Needs fontTools
(the STT venv has it).

The edits:
- U+06E1 (the mushaf's sukun) drew the round sukun: the font has the right
  glyph, `uni06E1`, with its anchors and GSUB rules, but cmap pointed the
  code point at `afii57458`.
- Pause marks (U+06D6-U+06DB) are enlarged around their mark anchor. Each
  one uses the same anchor in every GPOS lookup, so scaling about it keeps
  every attachment exact; the `.calt` variants are composites of them and
  follow along.
- U+00A0 maps to the space glyph (the King Fahd verse text uses it).
- Renamed, so it never clashes with an installed KFGQPC font.
"""
import argparse
import collections
import copy
import pathlib
import shutil

from fontTools.pens.boundsPen import BoundsPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables import ttProgram

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / 'tool' / 'font_lab' / 'sources' / 'KFGQPC-Hafs-v09.otf'
OUT = ROOT / 'tool' / 'font_lab' / 'build' / 'Tilawa-Hafs.otf'
SHIPPED = ROOT / 'assets' / 'fonts' / 'Tilawa-Hafs.otf'

FAMILY = 'Tilawa Hafs'
POSTSCRIPT = 'TilawaHafs-Regular'
WAQF = ['uni06D6', 'uni06D7', 'uni06D8', 'uni06D9', 'uni06DA', 'uni06DB']


def mark_anchors(font):
    """Every (glyph -> {(x, y)}) mark anchor in the mark and mkmk lookups."""
    found = collections.defaultdict(set)
    for lookup in font['GPOS'].table.LookupList.Lookup:
        for st in lookup.SubTable:
            if lookup.LookupType in (4, 5):
                arrays = [(st.MarkCoverage, st.MarkArray)]
            elif lookup.LookupType == 6:
                arrays = [(st.Mark1Coverage, st.Mark1Array)]
            else:
                continue
            for cov, arr in arrays:
                for g, rec in zip(cov.glyphs, arr.MarkRecord):
                    a = rec.MarkAnchor
                    found[g].add((a.XCoordinate, a.YCoordinate))
    return found


def mkmk_base_glyphs(font):
    """Glyphs that other marks attach *to* (mark-to-mark Mark2)."""
    out = set()
    for lookup in font['GPOS'].table.LookupList.Lookup:
        if lookup.LookupType == 6:
            for st in lookup.SubTable:
                out.update(st.Mark2Coverage.glyphs)
    return out


def transform_anchors(font, name, centre, s):
    """Moves [name]'s own mark anchors as its outline is scaled, so every
    attachment keeps the same relation to the ink."""
    cx, cy = centre
    for lookup in font['GPOS'].table.LookupList.Lookup:
        for st in lookup.SubTable:
            if lookup.LookupType in (4, 5):
                cov, arr = st.MarkCoverage, st.MarkArray
            elif lookup.LookupType == 6:
                cov, arr = st.Mark1Coverage, st.Mark1Array
            else:
                continue
            if name not in cov.glyphs:
                continue
            rec = arr.MarkRecord[cov.glyphs.index(name)]
            a = copy.deepcopy(rec.MarkAnchor)  # anchors may be shared
            a.XCoordinate = round(cx + s * (a.XCoordinate - cx))
            a.YCoordinate = round(cy + s * (a.YCoordinate - cy))
            rec.MarkAnchor = a


def refresh_bounds(font, name):
    glyf = font['glyf']
    glyf[name].recalcBounds(glyf)
    adv, _ = font['hmtx'][name]
    font['hmtx'][name] = (adv, glyf[name].xMin)


def composites_using(font, name):
    glyf = font['glyf']
    return [n for n in font.getGlyphOrder()
            if glyf[n].isComposite()
            and any(c.glyphName == name for c in glyf[n].components)]


def scale_glyph(font, name, centre, s):
    glyf = font['glyf']
    g = glyf[name]
    assert not g.isComposite(), name
    cx, cy = centre
    coords = g.coordinates
    for i, (x, y) in enumerate(coords):
        coords[i] = (cx + s * (x - cx), cy + s * (y - cy))
    coords.toInt()
    # Hints were written for the old outline.
    g.program = ttProgram.Program()
    g.program.fromBytecode(b'')
    refresh_bounds(font, name)
    transform_anchors(font, name, centre, s)
    for c in composites_using(font, name):
        refresh_bounds(font, c)


def rename(font):
    names = {
        1: FAMILY,
        2: 'Regular',
        3: f'Kiritex: {FAMILY}: based on KFGQPC Uthmanic Script HAFS 0.09',
        4: FAMILY,
        6: POSTSCRIPT,
        16: FAMILY,
        17: 'Regular',
    }
    table = font['name']
    for rec in list(table.names):
        if rec.nameID in (1, 3, 4, 6, 16, 17):
            table.removeNames(nameID=rec.nameID)
    for nid, text in names.items():
        table.setName(text, nid, 3, 1, 0x409)  # Windows, Unicode BMP, en-US
        table.setName(text, nid, 1, 0, 0)  # Mac, Roman, English
    version = table.getDebugName(5) or 'Version 0.09'
    table.setName(f'{version}; Tilawa edit', 5, 3, 1, 0x409)
    table.setName(f'{version}; Tilawa edit', 5, 1, 0, 0)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--waqf-scale', type=float, default=1.25)
    ap.add_argument('--install', action='store_true',
                    help=f'also copy the result to {SHIPPED.relative_to(ROOT)}')
    args = ap.parse_args()

    font = TTFont(SRC)
    order = set(font.getGlyphOrder())

    # 1. Mushaf sukun.
    assert 'uni06E1' in order
    for t in font['cmap'].tables:
        if t.isUnicode() and 0x06E1 in t.cmap:
            t.cmap[0x06E1] = 'uni06E1'

    # 2. Bigger pause marks, about their one anchor.
    anchors = mark_anchors(font)
    mkmk = mkmk_base_glyphs(font)
    for g in WAQF:
        assert len(anchors[g]) == 1, (g, anchors[g])
        assert g not in mkmk, f'{g} carries mark-to-mark anchors too'
        scale_glyph(font, g, next(iter(anchors[g])), args.waqf_scale)

    # 3. No-break space.
    for t in font['cmap'].tables:
        if t.isUnicode():
            t.cmap.setdefault(0x00A0, 'space')

    # 4. Name, and tables the edit makes stale.
    rename(font)
    for tag in ('DSIG', 'VDMX'):  # signature; per-size GDI extents
        if tag in font:
            del font[tag]

    OUT.parent.mkdir(parents=True, exist_ok=True)
    font.save(OUT)

    check = TTFont(OUT)
    gs = check.getGlyphSet()
    print(f'wrote {OUT.relative_to(ROOT)}')
    print(f"  ascent {check['hhea'].ascent}, head yMax {check['head'].yMax}")
    for g in WAQF:
        p = BoundsPen(gs)
        gs[g].draw(p)
        print(f'  {g}: yMax {round(p.bounds[3])}')
    if args.install:
        shutil.copyfile(OUT, SHIPPED)
        print(f'installed {SHIPPED.relative_to(ROOT)}')


if __name__ == '__main__':
    main()
