#!/usr/bin/env python3
# 生成 fcitx5 classicui 的 qianyu 浅色莓粉主题 PNG 素材（纯标准库，无第三方依赖）
import os, struct, zlib, sys

def png(path, w, h, px):
    rows = []
    for y in range(h):
        row = bytearray([0])
        for x in range(w):
            row += bytes(px[y][x])
        rows.append(bytes(row))
    raw = b"".join(rows)
    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    out = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    open(path, "wb").write(out)

def rounded_rect(w, h, r, fill, border=None, bw=0.0, ss=4):
    W, H = w * ss, h * ss
    img = [[(0, 0, 0, 0)] * W for _ in range(H)]
    R = r * ss
    B = bw * ss
    for y in range(H):
        for x in range(W):
            # 到圆角矩形内部的有符号距离（近似）
            px_, py_ = x + 0.5, y + 0.5
            dx = max(R - px_, 0) + max(px_ - (W - R), 0)
            dy = max(R - py_, 0) + max(py_ - (H - R), 0)
            d = (dx * dx + dy * dy) ** 0.5 - R  # <0 内部
            if d > 0:
                continue
            if border and d > -B:
                img[y][x] = border
            else:
                img[y][x] = fill
    # 下采样
    out = [[(0, 0, 0, 0)] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            rr = gg = bb = aa = 0
            for sy in range(ss):
                for sx in range(ss):
                    c = img[y * ss + sy][x * ss + sx]
                    rr += c[0] * c[3]; gg += c[1] * c[3]; bb += c[2] * c[3]; aa += c[3]
            if aa:
                out[y][x] = (rr // aa, gg // aa, bb // aa, aa // (ss * ss))
            else:
                out[y][x] = (0, 0, 0, 0)
    return out

outdir = sys.argv[1]
os.makedirs(outdir, exist_ok=True)
# 候选窗底板：48x48 奶白底 + 莓粉描边，圆角 14
panel = rounded_rect(48, 48, 14, (255, 251, 253, 255), border=(255, 175, 205, 255), bw=1.5)
png(os.path.join(outdir, "panel.png"), 48, 48, panel)
# 高亮候选：莓粉渐变感（纯色 + 轻描边），圆角 10
hl = rounded_rect(40, 40, 10, (255, 111, 160, 255), border=(255, 150, 188, 255), bw=1.0)
png(os.path.join(outdir, "highlight.png"), 40, 40, hl)
print("written", outdir)