#!/usr/bin/env bash
set -e

BASE_DIR="${1:-$HOME/rpi4-yocto}"
WORKSPACE="$BASE_DIR/bitbake-builds/sysOS"
BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$WORKSPACE/layers"

# 1. Clone upstream meta-raspberrypi at BASE_DIR and overlay custom initscripts
cd "$BASE_DIR"
[ -d meta-raspberrypi ] || git clone https://github.com/agherzan/meta-raspberrypi.git
cp -r "$BACKUP_DIR/meta-raspberrypi/recipes-core" "$BASE_DIR/meta-raspberrypi/"

# 2. Clone core Yocto layers
cd "$WORKSPACE/layers"
[ -d bitbake ] || git clone https://git.openembedded.org/bitbake
[ -d openembedded-core ] || git clone https://git.openembedded.org/openembedded-core
[ -d meta-openembedded ] || git clone https://git.openembedded.org/meta-openembedded

# 3. Restore custom meta-rpi-gateway layer
rm -rf "$WORKSPACE/layers/meta-rpi-gateway"
cp -r "$BACKUP_DIR/meta-rpi-gateway" "$WORKSPACE/layers/"

# 4. Restore build and build-tiny configurations
mkdir -p "$WORKSPACE/build/conf" "$WORKSPACE/build-tiny/conf"
cp "$BACKUP_DIR/configs/build/"* "$WORKSPACE/build/conf/"
cp "$BACKUP_DIR/configs/build-tiny/"* "$WORKSPACE/build-tiny/conf/"

# 5. Update hardcoded /root/rpi4-yocto paths to match this machine
sed -i "s|/root/rpi4-yocto|$BASE_DIR|g" \
    "$WORKSPACE/build/conf/bblayers.conf" \
    "$WORKSPACE/build-tiny/conf/bblayers.conf"

echo "Restore complete at $BASE_DIR"
echo "Build RPi 4:    cd $WORKSPACE && source layers/openembedded-core/oe-init-build-env build"
echo "Build RPi 3:    cd $WORKSPACE && source layers/openembedded-core/oe-init-build-env build-tiny"
