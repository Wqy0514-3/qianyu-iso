#!/bin/bash
for u in \
 https://download.gnome.org/sources/pygobject/3.54/ \
 https://download.gnome.org/sources/pygobject/3.54/pygobject-3.54.5.tar.xz \
 https://download.gnome.org/sources/pygobject/3.52/pygobject-3.52.3.tar.xz \
 https://download.gnome.org/sources/gobject-introspection/1.86/gobject-introspection-1.86.0.tar.xz \
 https://download.gnome.org/sources/gobject-introspection/1.84/gobject-introspection-1.84.0.tar.xz \
 https://files.pythonhosted.org/packages/source/P/PyGObject/pygobject-3.54.5.tar.gz ; do
  echo "== $u"
  curl -s -o /dev/null -w "%{http_code} %{size_download} %{time_total}\n" --max-time 25 "$u"
done
curl -s --max-time 25 https://download.gnome.org/sources/pygobject/ | grep -oE 'href="3\.[0-9]+/' | sort -u | tail -5