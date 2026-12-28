import re
p = "/root/qianyu-lfs/lfs/build/s5/mesa/mesa-25.2.6/meson.options"
s = open(p).read()
opts = re.findall(r"option\(\s*'([^']+)'(.*?)\n\)", s, re.S)
want = {"gallium-drivers","vulkan-drivers","platforms","glx","egl","gles1","gles2","gbm","llvm","valgrind","video-codecs","tools","zstd","expat","gallium-va","gallium-vdpau","gallium-xa"}
for n, body in opts:
    t = re.search(r"type\s*:\s*'([^']+)'", body)
    c = re.search(r"choices\s*:\s*\[(.*?)\]", body, re.S)
    if n in want:
        cc = " ".join(c.group(1).split())[:240] if c else ""
        print(n, "|", t.group(1) if t else "?", "|", cc)
print("ALL:", " ".join(n for n, _ in opts))