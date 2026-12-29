# With fonttools installed: python3 tools/cjk-font.py NotoSansSC.ttf fonts/cjk.ttf
# NotoSansSC.ttf is the variable font from google/fonts (ofl/notosanssc).
import sys
from base64 import b64encode

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

# GB2312 and Big5 level 1, plus Latin and CJK punctuation.
chars = set(range(0x20, 0x250)) | set(range(0x2010, 0x2040))
chars |= set(range(0x3000, 0x3040)) | set(range(0xFF00, 0xFFF0))
for encoding, first, second in [
    ('gb2312', range(0xA1, 0xF8), range(0xA1, 0xFF)),
    ('big5', range(0xA4, 0xC7), [*range(0x40, 0x7F), *range(0xA1, 0xFF)]),
]:
    for a in first:
        for b in second:
            try:
                chars.add(ord(bytes([a, b]).decode(encoding)))
            except UnicodeDecodeError:
                pass

font = TTFont(sys.argv[1])
options = subset.Options()
options.layout_features = []
options.hinting = False
options.name_IDs = ['*']
subsetter = subset.Subsetter(options)
subsetter.populate(unicodes=chars)
subsetter.subset(font)
font = instancer.instantiateVariableFont(font, {'wght': 400})
# Lines as high as those of Roku's own font, so Chinese fits where English does.
# Noto's are a third higher.
font['hhea'].ascent, font['hhea'].descent = 900, -200
font['OS/2'].sTypoAscender, font['OS/2'].sTypoDescender = 900, -200
font['OS/2'].usWinAscent, font['OS/2'].usWinDescent = 900, 200
font.save(sys.argv[2])

# If the subset changes, replace the base64 in Cjk_Han with this output.
bits = bytearray((0x9FFF - 0x4E00 + 8) // 8)
for cp in font.getBestCmap():
    if 0x4E00 <= cp <= 0x9FFF:
        i = cp - 0x4E00
        bits[i // 8] |= 1 << (i % 8)
print(b64encode(bits).decode())
