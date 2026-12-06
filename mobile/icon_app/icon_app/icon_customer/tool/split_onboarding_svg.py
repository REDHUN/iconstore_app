"""Split the authored onboarding scenes into one SVG per animated layer.

The onboarding illustrations are drawn as four complete scenes in
`assets/svg/onboarding_svg_{1..4}.svg`. `AnimatedIllustration` needs one file
per moving piece, so this script cuts each scene apart on its `<g id="...">`
groups and writes the pieces to `assets/illustrations/onboarding_scenes/`.

Every piece keeps the scene's original `viewBox`, so a layer drawn at full
width lands exactly where the artist put it — no positions to re-derive here or
in Dart. Re-run this after editing the artwork:

    python tool/split_onboarding_svg.py
"""

import os
import re
import xml.etree.ElementTree as ET

SVG_NS = 'http://www.w3.org/2000/svg'
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(HERE, 'assets', 'svg')
TARGET = os.path.join(HERE, 'assets', 'illustrations', 'onboarding_scenes')

ET.register_namespace('', SVG_NS)


def write(path, root_attrs, elements):
    """Write `elements` into a fresh SVG that reuses the scene's viewBox."""
    if not elements:
        return None
    root = ET.Element('{%s}svg' % SVG_NS)
    # width/height are dropped on purpose: the Dart side sizes every layer to
    # the illustration box, and a fixed width would fight it.
    for key in ('viewBox',):
        if key in root_attrs:
            root.set(key, root_attrs[key])
    for el in elements:
        root.append(el)
    ET.ElementTree(root).write(path, encoding='utf-8', xml_declaration=False)
    return path


def split(index):
    src = os.path.join(SOURCE, 'onboarding_svg_%d.svg' % index)
    tree = ET.parse(src)
    root = tree.getroot()

    base, deco, groups = [], [], []
    for el in list(root):
        tag = el.tag.split('}')[-1]
        gid = el.get('id')
        if tag == 'g' and gid:
            groups.append((gid, el))
        elif groups:
            # Decoration drawn over the groups in the original: keep it on top.
            deco.append(el)
        else:
            base.append(el)

    written = []
    stem = 'scene%d' % index
    written.append(write(os.path.join(TARGET, '%s_base.svg' % stem), root.attrib, base))
    for gid, el in groups:
        slug = re.sub(r'[^a-z0-9]+', '_', gid.lower()).strip('_')
        written.append(write(
            os.path.join(TARGET, '%s_%s.svg' % (stem, slug)), root.attrib, [el]))
    written.append(write(os.path.join(TARGET, '%s_deco.svg' % stem), root.attrib, deco))

    print('scene %d: %s' % (index, ', '.join(
        os.path.basename(p) for p in written if p)))


if __name__ == '__main__':
    os.makedirs(TARGET, exist_ok=True)
    for i in (1, 2, 3, 4):
        split(i)
