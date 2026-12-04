"""Extract Tern's hicolor icon set from its binary.

Tern embeds the PNGs its own desktop integration writes, as one contiguous run
of square icons ascending from 16 to 1024 px. Which sizes in between it ships
varies by release (0.9.43 dropped 512 px). The binary embeds other PNGs too,
some of them square 512 px images, so only that run counts. hicolor has no
1024 px size, so that icon becomes the scale-2 512 px one. The binary also
holds stray PNG signatures, so only a signature followed by an IHDR chunk
starts a PNG.
Usage: extract-icons.py BINARY HICOLOR_DIR
"""

import struct
import sys
from pathlib import Path

SIZES = (16, 32, 48, 64, 128, 256, 512, 1024)
DIRECTORIES = {size: f"{size}x{size}" for size in SIZES} | {1024: "512x512@2"}
SIGNATURE = b"\x89PNG\r\n\x1a\n"

binary, hicolor = Path(sys.argv[1]).read_bytes(), Path(sys.argv[2])

pngs = []
start = binary.find(SIGNATURE)
while start != -1:
    if binary[start + 12 : start + 16] != b"IHDR":
        start = binary.find(SIGNATURE, start + 1)
        continue
    width, height = struct.unpack(">II", binary[start + 16 : start + 24])
    end = binary.find(b"IEND", start) + 8
    pngs.append((start, end, width, height))
    start = binary.find(SIGNATURE, end)

chains = []
for png in pngs:
    if chains and png[0] == chains[-1][-1][1]:
        chains[-1].append(png)
    else:
        chains.append([png])

runs = [
    chain
    for chain in chains
    if all(width == height and width in SIZES for _, _, width, height in chain)
    and all(a[2] < b[2] for a, b in zip(chain, chain[1:]))
    and (chain[0][2], chain[-1][2]) == (SIZES[0], SIZES[-1])
]
if len(runs) != 1:
    sys.exit(
        f"expected one contiguous {SIZES[0]} to {SIZES[-1]} px icon run, found {len(runs)}"
    )

for begin, end, size, _ in runs[0]:
    target = hicolor / DIRECTORIES[size] / "apps" / "so.stencil.tern.png"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(binary[begin:end])
