#!/usr/bin/env python3
"""Convert the existing MacBridge artwork to a multi-resolution Windows icon on macOS."""
from pathlib import Path
import struct
import subprocess
import tempfile

root = Path(__file__).resolve().parent.parent
source = root / 'macOS/Resources/AppIcon.icns'
output = root / 'windows/Resources/AppIcon.ico'
frames = []
with tempfile.TemporaryDirectory(prefix='MacBridge-icons-') as directory:
    for size in (16, 24, 32, 48, 64, 128, 256):
        target = Path(directory) / f'{size}.ico'
        subprocess.run(['sips', '-z', str(size), str(size), '-s', 'format', 'ico', str(source), '--out', str(target)],
                       check=True, capture_output=True)
        data = target.read_bytes()
        reserved, kind, count = struct.unpack_from('<HHH', data)
        if (reserved, kind, count) != (0, 1, 1):
            raise RuntimeError('Expected one converted icon frame.')
        entry = data[6:22]
        length, offset = struct.unpack_from('<II', entry, 8)
        body = data[offset:offset + length]
        if len(body) != length:
            raise RuntimeError('Truncated icon frame.')
        frames.append((entry[:8], body))
position = 6 + 16 * len(frames)
directory = bytearray(struct.pack('<HHH', 0, 1, len(frames)))
for metadata, body in frames:
    directory.extend(metadata + struct.pack('<II', len(body), position))
    position += len(body)
output.parent.mkdir(parents=True, exist_ok=True)
output.write_bytes(directory + b''.join(body for _, body in frames))
print(output)
