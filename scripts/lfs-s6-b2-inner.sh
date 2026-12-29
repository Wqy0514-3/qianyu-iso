#!/bin/bash
# qianyu 阶段 6 批次 B2：GTK3 + NSPR + NSS + libevent + libvpx（+ Firefox 文件已由宿主机解包）
set -u
export PATH=/usr/bin:/usr/sbin
export MAKEFLAGS=-j6
export LC_ALL=POSIX
export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig
LOG=/tmp/s4-inner.log
: > "$LOG"
log() { echo "[$(date +%T)] $*" >> "$LOG"; }
done_() { [ -f "/tmp/ch8-$1.done" ]; }
mark()  { touch "/tmp/ch8-$1.done"; }
S6=/sources/s6
run() {
  name="$1"; shift
  if done_ "s6-$name"; then log "SKIP  $name"; return 0; fi
  log "START $name"
  if ( "$@" ) > "/tmp/ch8-s6-$name.log" 2>&1; then
    mark "s6-$name"; log "DONE  $name"
  else
    log "FAIL  $name"
    tail -40 "/tmp/ch8-s6-$name.log" >> "$LOG"
    exit 1
  fi
}
prep() { rm -rf "/build/s6/$1"; mkdir -p "/build/s6/$1"; cd "/build/s6/$1" || exit 1; }

step_gtk() {
  prep gtk; tar -xf "$S6/gtk-3.24.49.tar.xz" || exit 1; cd gtk-3.24.49 || exit 1
  meson setup build --prefix=/usr --libdir=lib --buildtype=release \
    -Dx11_backend=false -Dwayland_backend=true -Dbroadway_backend=false \
    -Dxinerama=no -Dcloudproviders=false -Dprofiler=false -Dtracker3=false \
    -Dcolord=no -Dgtk_doc=false -Dman=false -Dintrospection=false \
    -Ddemos=false -Dexamples=false -Dtests=false -Dinstalled_tests=false \
    -Dprint_backends=file || exit 1
  ninja -C build -j6 || exit 1
  ninja -C build install || exit 1
  ls -l /usr/lib/libgtk-3.so.0* /usr/lib/libgdk-3.so.0* | head -4
}

step_nspr() {
  prep nspr; tar -xf "$S6/nspr-4.41.tar.gz" || exit 1; cd nspr-4.41/nspr || exit 1
  ./configure --prefix=/usr --libdir=/usr/lib --enable-64bit --target=x86_64-pc-linux-gnu --disable-debug --enable-optimize --disable-static || exit 1
  make -j6 || exit 1
  make install || exit 1
  ls -l /usr/lib/libnspr4.so* /usr/lib/libplc4.so* | head -4
}

step_nss() {
  prep nss; tar -xf "$S6/nss-3.134.tar.gz" || exit 1; cd nss-3.134/nss || exit 1
  export NSS_USE_SYSTEM_SQLITE=1
  if [ ! -f ../dist/Release/lib/libnss3.so ]; then
    ./build.sh --opt --system-nspr --system-sqlite --disable-tests || { echo "nss build.sh 失败"; find . -maxdepth 3 -name '*.log' | head; exit 1; }
  fi
  D=../dist/Release
  [ -d "$D/lib" ] || D=dist/Release
  echo "dist=$D"; ls "$D" | head; ls "$D/lib" | head
  install -d /usr/lib /usr/include/nss /usr/bin
  cp -a "$D"/lib/*.so* /usr/lib/ || exit 1
  if [ -d ../dist/public/nss ]; then cp -a ../dist/public/nss/*.h /usr/include/nss/ 2>/dev/null || true; fi
  if [ -d ../dist/private/nss ]; then cp -a ../dist/private/nss/*.h /usr/include/nss/ 2>/dev/null || true; fi
  for b in certutil pk12util; do [ -x "$D/bin/$b" ] && install -m755 "$D/bin/$b" /usr/bin/; done
  ls -l /usr/lib/libnss3.so* /usr/lib/libnssutil3.so* /usr/lib/libsmime3.so* /usr/lib/libssl3.so* | head
}

step_libevent() {
  prep libevent; tar -xf "$S6/libevent-2.1.12.tar.gz" || exit 1; cd libevent-2.1.12-stable || exit 1
  ./configure --prefix=/usr --disable-static || exit 1
  make -j6 || exit 1
  make install || exit 1
  ls -l /usr/lib/libevent-2.1.so.7* | head -2
}

step_libvpx() {
  prep libvpx; tar -xf "$S6/libvpx-1.12.0.tar.gz" || exit 1; cd libvpx-1.12.0 || exit 1
  ASM=""
  if ! command -v yasm >/dev/null 2>&1 && ! command -v nasm >/dev/null 2>&1; then ASM="--target=generic-gnu"; fi
  echo "ASM=$ASM"
  TGT="--target=x86_64-linux-gcc"
  [ "$ASM" = "--target=generic-gnu" ] && TGT="--target=generic-gnu"
  ./configure --prefix=/usr $TGT --disable-static --enable-shared \
    --enable-vp8 --enable-vp9 --enable-vp9-highbitdepth \
    --disable-examples --disable-tools --disable-docs --disable-unit-tests $ASM || exit 1
  make -j6 || exit 1
  make install || exit 1
  ldconfig 2>/dev/null || true
  ls -l /usr/lib/libvpx.so.7* | head -3
}

run gtk      step_gtk
run nspr     step_nspr
run nss      step_nss
run libevent step_libevent
run libvpx   step_libvpx

log "B2 全部完成"
echo "== 验证 =="
ls -l /usr/lib/libgtk-3.so.0 /usr/lib/libnss3.so /usr/lib/libnspr4.so /usr/lib/libevent-2.1.so.7 /usr/lib/libvpx.so.7 2>&1 | head
exit 0