#!/usr/bin/env bash
set -e

BASE_DIR="${1:-$HOME/rpi-yocto}"
WORKSPACE="$BASE_DIR/bitbake-builds/sysOS"
BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$WORKSPACE/layers"

clone_at() {
    local url="$1" dir="$2" rev="$3"
    if [ ! -d "$dir" ]; then
        git clone "$url" "$dir"
        git -C "$dir" checkout "$rev"
    fi
}

# 1. Clone meta-raspberrypi & meta-openembedded at BASE_DIR and overlay custom initscripts
cd "$BASE_DIR"
clone_at https://github.com/agherzan/meta-raspberrypi.git meta-raspberrypi 7b5b443
clone_at https://git.openembedded.org/meta-openembedded meta-openembedded 84efcbde0b

rm -rf "$BASE_DIR/meta-raspberrypi/recipes-core/initscripts"
mkdir -p "$BASE_DIR/meta-raspberrypi/recipes-core"
cp -r "$BACKUP_DIR/meta-raspberrypi/recipes-core/initscripts" "$BASE_DIR/meta-raspberrypi/recipes-core/"

# 2. Clone core Yocto layers inside bitbake-builds/sysOS/layers
cd "$WORKSPACE/layers"
clone_at https://git.openembedded.org/bitbake bitbake a9571f6fb
clone_at https://git.openembedded.org/openembedded-core openembedded-core 1e67321f4f
clone_at https://git.yoctoproject.org/meta-yocto meta-yocto b7d7bec2

# 3. Restore custom meta-rpi-gateway layer
rm -rf "$WORKSPACE/layers/meta-rpi-gateway"
cp -r "$BACKUP_DIR/meta-rpi-gateway" "$WORKSPACE/layers/"

# 4. Restore build and build-tiny configurations
mkdir -p "$WORKSPACE/build/conf" "$WORKSPACE/build-tiny/conf"
cp "$BACKUP_DIR/configs/build/"* "$WORKSPACE/build/conf/"
cp "$BACKUP_DIR/configs/build-tiny/"* "$WORKSPACE/build-tiny/conf/"

# 5. Update hardcoded /root/rpi-yocto paths in bblayers.conf and local.conf to match this machine
sed -i "s|/root/rpi-yocto|$BASE_DIR|g" \
    "$WORKSPACE/build/conf/bblayers.conf" \
    "$WORKSPACE/build/conf/local.conf" \
    "$WORKSPACE/build-tiny/conf/bblayers.conf" \
    "$WORKSPACE/build-tiny/conf/local.conf"

echo "Restore complete at $BASE_DIR"
echo "Build RPi 4:    cd $WORKSPACE && source layers/openembedded-core/oe-init-build-env build"
echo "Build RPi 3:    cd $WORKSPACE && source layers/openembedded-core/oe-init-build-env build-tiny"
