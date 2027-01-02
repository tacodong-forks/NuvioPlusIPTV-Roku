# With fonttools installed:
#   python3 tools/signs-font.py FOLDER fonts/signs.ttf
# FOLDER holds these files from google/fonts (ofl/): sans.ttf (notosans), sym1.ttf
# (notosanssymbols), sym2.ttf (notosanssymbols2), emoji.ttf (notoemoji) and
# math.ttf (notosansmath). Prints the ranges for Rich_Ranges in components/Rich.brs.
import os
import sys
import tempfile

from fontTools import subset
from fontTools.merge import Merger
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem
from fontTools.varLib import instancer

folder, target = sys.argv[1:]
# What add-ons use to format a source: raised letters, small capitals, signs and emoji.
# Earlier files win. Emoji come first where people expect an emoji.
wanted = set(range(0x250, 0x300)) | set(range(0x1D00, 0x1DC0)) | set(range(0x1E00, 0x1F00))
wanted |= set(range(0x2010, 0x2028)) | set(range(0x2030, 0x205F)) | set(range(0x2070, 0x20D0))
wanted |= set(range(0x2100, 0x2C00)) | {0x3008, 0x3009, 0x300A, 0x300B, 0x300C, 0x300D, 0x3010, 0x3011}
wanted |= set(range(0xA720, 0xA7FF)) | set(range(0x1D400, 0x1D800)) | set(range(0x1F000, 0x1FB00))
wanted -= set(range(0x2800, 0x2900)) | set(range(0x1F1E6, 0x1F200)) | set(range(0x1F3FB, 0x1F400))
files = [('sans', {'wght': 500, 'wdth': 100}), ('sym1', {'wght': 500}), ('emoji', {'wght': 500}), ('sym2', None), ('math', None)]
taken, parts = set(), []
work = tempfile.mkdtemp()
for name, axes in files:
    font = TTFont(os.path.join(folder, name + '.ttf'))
    chars = (set(font.getBestCmap()) & wanted) - taken
    if name == 'emoji':
        # Only an outline there; the signs font has them filled in.
        chars -= {0x26A1, 0x2B50, 0x2605}
    taken |= chars
    options = subset.Options()
    options.layout_features = []
    options.hinting = False
    options.drop_tables += ['GSUB', 'GPOS', 'GDEF', 'MATH', 'STAT', 'meta', 'vhea', 'vmtx', 'VORG', 'DSIG']
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=chars)
    subsetter.subset(font)
    if axes:
        font = instancer.instantiateVariableFont(font, axes)
    scale_upem(font, 1000)
    path = os.path.join(work, name + '.ttf')
    font.save(path)
    parts.append(path)
font = Merger().merge(parts)
# As high as the lines of Roku's own font, so a sign doesn't push lines apart.
font['hhea'].ascent, font['hhea'].descent, font['hhea'].lineGap = 900, -200, 0
font['OS/2'].sTypoAscender, font['OS/2'].sTypoDescender, font['OS/2'].sTypoLineGap = 900, -200, 0
font['OS/2'].usWinAscent, font['OS/2'].usWinDescent = 900, 200
font.save(target)
ranges = []
for cp in sorted(font.getBestCmap()):
    if cp < 0x250:
        continue
    if ranges and cp == ranges[-1][1] + 1:
        ranges[-1][1] = cp
    else:
        ranges.append([cp, cp])
print(len(ranges), 'ranges')
flat = ', '.join(str(n) for r in ranges for n in r)
print(flat)
