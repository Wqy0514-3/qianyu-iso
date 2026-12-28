import re, glob
p = glob.glob("/root/qianyu-lfs/lfs/build/s5/mesa/../wlroots/wlroots-*/meson_options.txt") + glob.glob("/root/qianyu-lfs/lfs/build/s5/wlroots/wlroots-*/meson.options")
s = open(p[0]).read()
for m in re.finditer(r"option\(\s*'([^']+)'(.*?)\)\n", s, re.S):
    n, b = m.group(1), m.group(2)
    t = re.search(r"type\s*:\s*'([^']+)'", b)
    c = re.search(r"choices\s*:\s*\[(.*?)\]", b, re.S)
    print(n, "|", t.group(1) if t else "?", "|", " ".join(c.group(1).split())[:200] if c else "")
print(p)