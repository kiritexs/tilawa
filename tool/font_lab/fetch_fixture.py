"""Snapshot the words of a few hard-to-render verses, in both quran.com
encodings, for the font lab (test/font_lab). Tests can't use the network,
so the lab reads this file instead.

    python tool/font_lab/fetch_fixture.py

Verses: waqf marks (incl. the paired ۛ of 2:2), the saktah ۜ, stacked
marks (shadda + vowel + madd), the opening letters, and long verses.
"""
import json
import pathlib
import urllib.request

VERSES = [
    '1:7',    # shadda + madd stacks (ٱلضَّآلِّينَ)
    '2:1',    # opening letters with madd (الٓمٓ)
    '2:2',    # paired waqf ۛ … ۛ, dagger alif, tanween
    '2:255',  # long verse, many waqf marks
    '18:1',   # saktah (ۜ) at the verse end
    '36:52',  # saktah mid-verse
    '75:27',  # saktah: مَنۡۜ رَاقٖ
    '83:14',  # saktah: بَلۡۜ رَانَ
    '67:1',   # common short verse
    '4:176',  # very long verse
]
FIELDS = 'text_uthmani,text_qpc_hafs'
OUT = pathlib.Path(__file__).resolve().parents[2] / 'test' / 'font_lab' / 'verses.json'

out = {}
for key in VERSES:
    url = (f'https://api.quran.com/api/v4/verses/by_key/{key}'
           f'?words=true&word_fields={FIELDS}')
    with urllib.request.urlopen(urllib.request.Request(
            url, headers={'User-Agent': 'tilawa-font-lab'}), timeout=30) as r:
        verse = json.load(r)['verse']
    words = [w for w in verse['words'] if w['char_type_name'] == 'word']
    out[key] = {
        'uthmani': [w['text_uthmani'] for w in words],
        'qpc_hafs': [w['text_qpc_hafs'] for w in words],
    }
OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding='utf-8')
print(f'wrote {OUT} ({len(out)} verses)')
