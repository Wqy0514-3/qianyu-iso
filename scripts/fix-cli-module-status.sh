set -e
F=/root/qianyu-build/rootfs/usr/bin/qianyu
sed -n '97,102p' "$F"
cat > /tmp/newblock.txt <<'EOF'
    status)
      shift || true
      local name="${1:-}" m=""
      [ -n "$name" ] || { echo "用法: qianyu module status <名称>" >&2; return 2; }
      for m in "$QIANYU_MODULE_DIR/$name" "$QIANYU_MODULE_DIR/$name.sh" "$QIANYU_MODULE_DIR"/*-"$name".sh; do
        [ -f "$m" ] && break
        m=""
      done
      [ -n "$m" ] || { echo "未找到模块: $name" >&2; return 1; }
      bash "$m" status ;;
EOF
perl -e 'open(F,"<:utf8",$ARGV[0]) or die; my @l=<F>; close F; open(N,"<:utf8","/tmp/newblock.txt") or die; my @n=<N>; close N; die "unexpected: $l[96]" unless $l[96]=~/status\)/; die "unexpected end: $l[101]" unless $l[101]=~/bash "\$m" status/; splice(@l,96,6,@n); open(O,">:utf8",$ARGV[0]) or die; print O @l; close O; print "patched\n";' "$F"
bash -n "$F" && echo SYNTAX_OK
sed -n '95,112p' "$F"
cp -p "$F" /root/qianyu-build/qianyu-cli.bak 2>/dev/null || true
date