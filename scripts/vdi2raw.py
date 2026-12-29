#!/usr/bin/env python3
# 简易 VDI → 稀疏 RAW 转换（仅用于离线诊断 qianyu 虚拟机磁盘，不进入系统）
import struct, sys

src, dst = sys.argv[1], sys.argv[2]
f = open(src, "rb")
hdr = f.read(0x200)
off_blocks, off_data = struct.unpack_from("<II", hdr, 0x154)
block_size = struct.unpack_from("<I", hdr, 0x178)[0]
blocks = struct.unpack_from("<I", hdr, 0x180)[0]
print("VDI block", block_size, "blocks", blocks, "off_blocks", off_blocks, "off_data", off_data)
f.seek(off_blocks)
bmap = struct.unpack_from("<%dI" % blocks, f.read(4 * blocks))
out = open(dst, "wb")
out.truncate(blocks * block_size)
written = 0
for i, b in enumerate(bmap):
    if b in (0xFFFFFFFF, 0xFFFFFFFE):
        continue
    f.seek(off_data + b * block_size)
    data = f.read(block_size)
    if not data:
        continue
    out.seek(i * block_size)
    out.write(data)
    written += 1
print("written blocks:", written)
out.close()