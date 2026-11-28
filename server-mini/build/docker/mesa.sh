#!/bin/bash
# gta2 mesa: cross-build latest Mesa (panfrost Midgard only) for arm64, tuned for Cortex-A53 + Mali-T830
set -e
V=${MESA_VER:-26.3.0}
export DEBIAN_FRONTEND=noninteractive
dpkg --add-architecture arm64
sed -i 's#^URIs: http://archive.ubuntu.com/ubuntu/#URIs: http://archive.ubuntu.com/ubuntu/\nArchitectures: amd64#;s#^URIs: http://security.ubuntu.com/ubuntu/#URIs: http://security.ubuntu.com/ubuntu/\nArchitectures: amd64#' /etc/apt/sources.list.d/ubuntu.sources
cat > /etc/apt/sources.list.d/ports.sources <<EOF
Types: deb
URIs: http://ports.ubuntu.com/ubuntu-ports/
Suites: noble noble-updates
Components: main universe
Architectures: arm64
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
apt-get update -qq
apt-get install -y -qq git curl xz-utils python3-pip python3-mako python3-yaml python3-ply pkg-config ninja-build bison flex glslang-tools \
  gcc-aarch64-linux-gnu g++-aarch64-linux-gnu \
  libdrm-dev:arm64 libexpat1-dev:arm64 zlib1g-dev:arm64 libzstd-dev:arm64 libwayland-dev:arm64 libwayland-egl-backend-dev:arm64 wayland-protocols libwayland-bin \
  libx11-dev:arm64 libxext-dev:arm64 libxfixes-dev:arm64 libxcb-glx0-dev:arm64 libxcb-shm0-dev:arm64 libxcb-dri3-dev:arm64 libxcb-present-dev:arm64 \
  libxcb-sync-dev:arm64 libxshmfence-dev:arm64 libxxf86vm-dev:arm64 libxrandr-dev:arm64 libxcb-randr0-dev:arm64 libx11-xcb-dev:arm64 libudev-dev:arm64 libdrm-dev llvm-18-dev clang-18 libclang-18-dev libclc-18-dev libllvmspirvlib-18-dev spirv-tools libclang-cpp18-dev python3-pycparser >/dev/null
pip3 install -q --break-system-packages 'meson>=1.4' packaging
cd /work
[ -d mesa-$V ] || curl -fsSL https://archive.mesa3d.org/mesa-$V.tar.xz | tar xJ
cd mesa-$V
# stage 1: host tools (mesa_clc, vtn_bindgen2) for the build machine
if ! command -v panfrost_compile >/dev/null; then
  rm -rf bh; meson setup bh --prefix=/usr/local -Dbuildtype=release -Dgallium-drivers=panfrost -Dvulkan-drivers= -Dplatforms= -Dglx=disabled -Degl=disabled -Dgbm=disabled -Dopengl=false -Dgles1=disabled -Dgles2=disabled \
    -Dllvm=enabled -Dmesa-clc=enabled -Dinstall-mesa-clc=true -Dprecomp-compiler=enabled -Dinstall-precomp-compiler=true -Dtools= -Dbuild-tests=false
  ninja -C bh -j$(nproc) install >/dev/null
fi
cat > /work/cross.txt <<EOF
[binaries]
c = 'aarch64-linux-gnu-gcc'
cpp = 'aarch64-linux-gnu-g++'
ar = 'aarch64-linux-gnu-ar'
strip = 'aarch64-linux-gnu-strip'
pkg-config = 'pkg-config'
[built-in options]
c_args = ['-mcpu=cortex-a53', '-O2']
cpp_args = ['-mcpu=cortex-a53', '-O2']
[properties]
pkg_config_libdir = '/usr/lib/aarch64-linux-gnu/pkgconfig:/usr/share/pkgconfig'
[host_machine]
system = 'linux'
cpu_family = 'aarch64'
cpu = 'cortex-a53'
endian = 'little'
EOF
rm -rf b
meson setup b --cross-file /work/cross.txt --prefix=/opt/gta2-mesa --libdir=lib \
  -Dbuildtype=release -Db_ndebug=true \
  -Dgallium-drivers=panfrost -Dvulkan-drivers= -Dplatforms=wayland,x11 \
  -Dgbm=enabled -Degl=enabled -Dgles1=disabled -Dgles2=enabled -Dopengl=true -Dglx=dri \
  -Dllvm=disabled -Dmesa-clc=system -Dprecomp-compiler=system -Dshared-glapi=enabled -Dvalgrind=disabled -Dlibunwind=disabled -Dzstd=enabled \
  -Dgallium-va=disabled -Dgallium-rusticl=false -Dtools= -Dbuild-tests=false
ninja -C b -j$(nproc)
DESTDIR=/work/out ninja -C b install >/dev/null
cd /work/out && tar czf /work/gta2-mesa-$V-arm64.tgz opt
ls -l /work/gta2-mesa-$V-arm64.tgz; echo BUILD_OK
