#!/bin/bash
# Build a smaller Godot engine for release exports of the game for Linux: without 3D, Vulkan, and everything else that
# the game doesn't use. The export picks it up by itself (see addons/export_used_assets).
#
# Run this again after updating Godot, or delete bin/export_templates to go back to the normal engine.
# Needs curl, a C++ compiler, python3 with pip, and the X11/Wayland/audio development packages from
# https://docs.godotengine.org/en/stable/engine_details/development/compiling/compiling_for_linuxbsd.html
# The result needs a glibc at least as new as this computer's.
#
# If a feature of the engine is missing in exported builds, add its module to MODULES.
set -euo pipefail
cd "$(dirname "$0")/.."
PROJECT=$PWD

MODULES=(gdscript freetype text_server_fb svg webp ogg vorbis mp3 noise regex tilemap godot_physics_2d)
VERSION=$(godot --version | sed -E 's/^([0-9.]+)\.([a-z]+[0-9]*)\..*/\1-\2/') # e.g. 4.8-stable
WORK=${BUILD_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/godot-export-template}
SOURCE=$WORK/godot-$VERSION
OUTPUT=$PROJECT/bin/export_templates/$VERSION

mkdir -p "$WORK" "$OUTPUT"
if [ ! -f "$SOURCE/SConstruct" ]; then
	echo "Downloading the source of Godot $VERSION..."
	mkdir -p "$SOURCE"
	curl -fL "https://github.com/godotengine/godot/archive/refs/tags/$VERSION.tar.gz" | tar xz --strip-components=1 -C "$SOURCE"
fi
PYTHON=
for candidate in python3 /usr/bin/python3 python3.{14,13,12,11,10}; do
	if "$candidate" -c 'import sys; sys.exit(sys.version_info < (3, 10))' 2>/dev/null; then
		PYTHON=$candidate
		break
	fi
done
[ -n "$PYTHON" ] || { echo "Needs Python 3.10 or newer"; exit 1; }
PYTHON_VERSION=$("$PYTHON" -c 'import sys; print("%d.%d" % sys.version_info[:2])')
if [ ! -d "$WORK/pylib-$PYTHON_VERSION" ]; then
	# the build tool, kept apart from the system's packages
	python3 -m pip install --quiet --target "$WORK/pylib-$PYTHON_VERSION" --python-version "$PYTHON_VERSION" \
		--only-binary=:all: scons zstandard
fi
export PYTHONPATH=$WORK/pylib-$PYTHON_VERSION

OPTIONS=()
for module in "${MODULES[@]}"; do
	OPTIONS+=("module_${module}_enabled=yes")
done
cd "$SOURCE"
"$PYTHON" -m SCons -j"$(nproc)" platform=linuxbsd arch=x86_64 target=template_release production=yes lto=full optimize=size \
	scu_build=yes scu_limit=8 \
	disable_3d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes disable_xr=yes \
	vulkan=no forward_plus_renderer=no forward_mobile_renderer=no \
	accesskit=no speechd=no minizip=no brotli=no builtin_certs=no \
	modules_enabled_by_default=no "${OPTIONS[@]}"
cp bin/godot.linuxbsd.template_release.x86_64 "$OUTPUT/linux_release.x86_64"
echo "Built $OUTPUT/linux_release.x86_64 ($(du -h "$OUTPUT/linux_release.x86_64" | cut -f1))"
