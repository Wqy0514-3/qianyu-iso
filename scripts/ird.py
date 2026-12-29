import struct

d = open('/tmp/initrd.raw', 'rb').read()
n = len(d)

def parse_cpio(off):
    """返回 (结束偏移, 条目数, 是否有 TRAILER)"""
    count = 0
    while True:
        if off + 110 > n:
            return off, count, False
        magic = d[off:off+6]
        if magic not in (b'070701', b'070702'):
            return off, count, False
        hdr = d[off:off+110]
        fields = [int(hdr[6+i*8:6+(i+1)*8], 16) for i in range(13)]
        namesize = fields[11]
        filesize = fields[6]
        name = d[off+110:off+110+namesize-1]
        off += 110 + namesize
        off = (off + 3) & ~3
        off += filesize
        off = (off + 3) & ~3
        count += 1
        if name == b'TRAILER!!!':
            return off, count, True

off = 0
archives = []
while off < n:
    start = off
    end, cnt, ok = parse_cpio(off)
    if ok and cnt > 1:
        archives.append((start, end, cnt))
        off = end
        # 对齐到 512?
        while off < n and d[off] == 0 and (off - end) < 512:
            off += 1
        continue
    # 不是 cpio：检测压缩格式
    if d[off:off+4] == b'\x28\xb5\x2f\xfd':
        archives.append((start, n, 'zstd'))
        break
    if d[off:off+3] == b'\x1f\x8b\x08':
        archives.append((start, n, 'gzip'))
        break
    if d[off:off+6] == b'\xfd7zXZ\x00':
        archives.append((start, n, 'xz'))
        break
    print('unknown at', off, d[off:off+16])
    break
for a in archives:
    print(a, 'size', a[1]-a[0])
open('/tmp/parsed.txt', 'w').write(repr(archives))