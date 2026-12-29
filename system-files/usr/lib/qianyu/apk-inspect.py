#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# qianyu 安卓应用安装器 —— APK 信息读取辅助脚本
# 读取 APK 内的二进制 AndroidManifest.xml 与 resources.arsc，
# 输出应用名称、包名、版本、申请的危险权限等（供 qianyu-apk 调用）。
# 仅使用 Python 标准库。
import sys, zipfile, struct

UTF8_FLAG = 0x100

def read_varint(buf, pos, is_utf8):
    if is_utf8:
        b = buf[pos]; pos += 1
        if b & 0x80:
            b = ((b & 0x7f) << 8) | buf[pos]; pos += 1
        return b, pos
    else:
        v = struct.unpack_from('<H', buf, pos)[0]; pos += 2
        if v & 0x8000:
            v = ((v & 0x7fff) << 16) | struct.unpack_from('<H', buf, pos)[0]; pos += 2
        return v, pos

def parse_string_pool(buf, off):
    typ, hdr, size = struct.unpack_from('<HHI', buf, off)
    count, style_count, flags, strings_start, styles_start = struct.unpack_from('<IIIII', buf, off + 8)
    is_utf8 = bool(flags & UTF8_FLAG)
    offsets = struct.unpack_from('<%dI' % count, buf, off + hdr)
    base = off + strings_start
    out = []
    for o in offsets:
        p = base + o
        if is_utf8:
            _, p = read_varint(buf, p, True)
            n, p = read_varint(buf, p, True)
            out.append(buf[p:p+n].decode('utf-8', 'replace'))
        else:
            n, p = read_varint(buf, p, False)
            out.append(buf[p:p+n*2].decode('utf-16-le', 'replace'))
    return out, size

def get_pool_str(pool, idx):
    if pool is None or idx < 0 or idx >= len(pool):
        return ''
    return pool[idx]

def parse_axml(data):
    info = {'elements': []}
    off = 8
    n = len(data)
    pool = None
    res_map = []
    while off + 8 <= n:
        typ, hdr, size = struct.unpack_from('<HHI', data, off)
        if size < 8:
            break
        if typ == 0x0001:
            pool, _ = parse_string_pool(data, off)
        elif typ == 0x0180:
            cnt = (size - hdr) // 4
            res_map = list(struct.unpack_from('<%dI' % cnt, data, off + hdr))
        elif typ == 0x0102:  # start element
            # header: 8 chunk + line(4) comment(4) ns(4) name(4) attrStart(2) attrSize(2) attrCount(2) ...
            ns, name = struct.unpack_from('<ii', data, off + 16)
            attr_start, attr_size, attr_count = struct.unpack_from('<HHH', data, off + 24)
            el = {'name': get_pool_str(pool, name), 'attrs': {}}
            apos = off + 16 + attr_start
            for i in range(attr_count):
                ap = apos + i * attr_size
                if ap + 20 > off + size:
                    break
                ans, aname, raw, vsize, res0, dtype, vdata = struct.unpack_from('<iiiHBBI', data, ap)
                attr_name = get_pool_str(pool, aname)
                el['attrs'][attr_name] = {
                    'ns': get_pool_str(pool, ans),
                    'raw': get_pool_str(pool, raw) if raw >= 0 else '',
                    'type': dtype,
                    'data': vdata,
                }
            info['elements'].append(el)
        off += size if size else 8
    return info, pool

def load_arsc(data):
    """返回 (全局字符串池, {res_id: 字符串值})"""
    global_pool = None
    values = {}
    if not data or len(data) < 12:
        return global_pool, values
    typ, hdr, total = struct.unpack_from('<HHI', data, 0)
    if typ != 0x0002:
        return global_pool, values
    pkg_count = struct.unpack_from('<I', data, 8)[0]
    off = hdr
    n = len(data)
    pkg_start = None
    while off + 8 <= n:
        t, h, s = struct.unpack_from('<HHI', data, off)
        if s < 8:
            break
        if t == 0x0001 and global_pool is None:
            global_pool, _ = parse_string_pool(data, off)
        elif t == 0x0200:
            pkg_start = off
            break
        off += s
    if pkg_start is None or global_pool is None:
        return global_pool, values
    # package chunk
    pkg_id = data[pkg_start + 8]
    type_strings_off, = struct.unpack_from('<I', data, pkg_start + 268)
    key_strings_off, = struct.unpack_from('<I', data, pkg_start + 276)
    type_pool, _ = parse_string_pool(data, pkg_start + type_strings_off)
    # 遍历包内子块
    pkg_size = struct.unpack_from('<I', data, pkg_start + 4)[0]
    end = min(pkg_start + pkg_size, n)
    p = pkg_start + struct.unpack_from('<H', data, pkg_start + 2)[0]
    cand = {}
    while p + 8 <= end:
        t, h, s = struct.unpack_from('<HHI', data, p)
        if s < 8:
            break
        if t == 0x0201:  # RES_TABLE_TYPE
            t_id = data[p + 8]
            flags = data[p + 9]
            entry_count, entries_start = struct.unpack_from('<II', data, p + 12)
            cfg_off = p + 20
            cfg_size = struct.unpack_from('<I', data, cfg_off)[0]
            # 语言/国家位于 config+8/+10
            lang = b''
            country = b''
            try:
                lang = data[cfg_off + 8:cfg_off + 10]
                country = data[cfg_off + 10:cfg_off + 12]
            except Exception:
                pass
            score = 0
            if lang == b'\x00\x00':
                score = 5
            elif lang == b'zh':
                score = 8 if country == b'CN' else 7
            else:
                score = 2
            offs = struct.unpack_from('<%dI' % entry_count, data, p + h)
            for eidx, eo in enumerate(offs):
                if eo == 0xFFFFFFFF:
                    continue
                rid = (pkg_id << 24) | (t_id << 16) | eidx
                ep = p + entries_start + eo
                if ep + 8 > p + s:
                    continue
                esize, eflags = struct.unpack_from('<HH', data, ep)
                if eflags & 0x0001:  # 复杂条目（bag）跳过
                    continue
                if eflags & 0x0008:  # 紧凑条目
                    dtype = (eflags >> 8) & 0xff
                    vdata = struct.unpack_from('<I', data, ep + 4)[0]
                else:
                    vsize, res0, dtype, vdata = struct.unpack_from('<HBBI', data, ep + 8)
                if dtype == 0x03:
                    val = get_pool_str(global_pool, vdata)
                elif 0x10 <= dtype <= 0x1f:
                    val = str(vdata)
                else:
                    continue
                if not val:
                    continue
                old = cand.get(rid)
                if old is None or score >= old[0]:
                    cand[rid] = (score, val)
        p += s
    for k, v in cand.items():
        values[k] = v[1]
    return global_pool, values

def main():
    if len(sys.argv) < 2:
        print("usage: apk-inspect.py <file.apk>")
        return 2
    path = sys.argv[1]
    try:
        z = zipfile.ZipFile(path)
        manifest = z.read('AndroidManifest.xml')
    except Exception as e:
        print("error=%s" % e)
        return 1
    axml, spool = parse_axml(manifest)
    arsc = None
    try:
        arsc = z.read('resources.arsc')
    except KeyError:
        pass
    gp, values = load_arsc(arsc)

    def resolve(attr):
        if attr is None:
            return ''
        if attr['raw']:
            return attr['raw']
        t, d = attr['type'], attr['data']
        if t == 0x03:
            return get_pool_str(spool, d)
        if t == 0x01:
            if d in values:
                return values[d]
            ref = d
            # 可能指向另一包（如 0x02/0x01）；做一次简单解析映射
            return values.get((ref & 0x00ffffff) | 0x7f000000, '')
        if 0x10 <= t <= 0x1f:
            return str(d)
        return ''

    pkg = name = version = ''
    version_code = ''
    perms = []
    for el in axml['elements']:
        en = el['name']
        a = el['attrs']
        if en == 'manifest':
            pkg = resolve(a.get('package'))
            version = resolve(a.get('versionName'))
            vc = resolve(a.get('versionCode'))
            version_code = vc
        elif en == 'application' and not name:
            name = resolve(a.get('label'))
        elif en in ('uses-permission', 'uses-permission-sdk-23'):
            p = resolve(a.get('name'))
            if p and p not in perms:
                perms.append(p)
    if not name:
        name = pkg.split('.')[-1] if pkg else ''
    out = []
    out.append('package=' + pkg)
    out.append('name=' + name.replace('\n', ' ').strip())
    out.append('version=' + version)
    out.append('version_code=' + version_code)
    out.append('perms=' + ','.join(perms))
    sys.stdout.reconfigure(encoding='utf-8')
    print('\n'.join(out))
    return 0

if __name__ == '__main__':
    sys.exit(main())