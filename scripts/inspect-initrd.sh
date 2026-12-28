#!/bin/bash
# 检测并解包 casper initrd（自动跳过早期微码 cpio，识别主压缩格式）
set -e
IRD=/root/qianyu-build/iso_tree/casper/initrd
cp "$IRD" /root/qianyu-build/rootfs/tmp/initrd.raw
chroot /root/qianyu-build/rootfs python3 - <<'PY'
import gzip, lzma, subprocess, os
d = open('/tmp/initrd.raw','rb').read()
print('total', len(d))
magics = {b'\x1f\x8b\x08':'gzip', b'\x28\xb5\x2f\xfd':'zstd', b'\xfd7zXZ\x00':'xz', b'\x04\x22\x4d\x18':'lz4'}
pos = 0
while True:
    # 跳过 cpio 早期段：找 TRAILER!!!
    i = d.find(b'TRAILER!!!', pos)
    if i < 0: break
    # cpio 头之后按 4 字节对齐
    j = i + len(b'TRAILER!!!')
    j = (j + 3) & ~3
    # 找下一个 magic
    cand = []
    for m, name in magics.items():
        k = d.find(m, j)
        if k >= 0: cand.append((k, name))
    if cand:
        k, name = min(cand)
        print('compressed part:', name, 'at', k, 'size', len(d)-k)
        open('/tmp/main.'+name,'wb').write(d[k:])
    break
PY
ls -la /root/qianyu-build/rootfs/tmp/main.* 2>/dev/null || true
F=$(ls /root/qianyu-build/rootfs/tmp/main.* 2>/dev/null | head -1)
case "$F" in
  *.gzip) zcat "$F" > /root/qianyu-build/rootfs/tmp/main.cpio ;;
  *.zstd) zstd -d -c "$F" > /root/qianyu-build/rootfs/tmp/main.cpio ;;
  *.xz)   xz -d -c "$F" > /root/qianyu-build/rootfs/tmp/main.cpio ;;
  *.lz4)  lz4 -d -c "$F" > /root/qianyu-build/rootfs/tmp/main.cpio ;;
  *) echo "no compressed part found"; exit 0 ;;
esac
mkdir -p /root/qianyu-build/rootfs/tmp/ird_main
cd /root/qianyu-build/rootfs/tmp/ird_main
cpio -id < /root/qianyu-build/rootfs/tmp/main.cpio 2>/dev/null || true
echo "--- top level:"; ls
echo "--- casper-bottom:"; ls scripts/casper-bottom 2>/dev/null | head -40
echo "--- autologin:"; cat scripts/casper-bottom/15autologin 2>/dev/null | head -60