# BMC-Manager — Yocto Embedded Linux Image for Raspberry Pi Serial & Web Console Gateways

A reproducible, lightweight Yocto Project configuration for building custom headless embedded Linux images for **Raspberry Pi 3** and **Raspberry Pi 4** acting as out-of-band serial-to-network and web-terminal console gateways (BMC Managers).

---

## Repository Structure

```text
BMC-Manager/
├── configs/
│   ├── build/                  # Configuration for Raspberry Pi 4 (raspberrypi4-64)
│   │   ├── bblayers.conf
│   │   └── local.conf
│   └── build-tiny/             # Minimal footprint configuration for Raspberry Pi 3 (raspberrypi3-64)
│       ├── bblayers.conf
│       └── local.conf
├── meta-raspberrypi/           # Custom overlay applied onto upstream meta-raspberrypi
│   └── recipes-core/
│       └── initscripts/        # SysVinit scripts (ser2net.init, ttyd-serial.init, ser2net.yaml) used by build/
├── meta-rpi-gateway/           # Dedicated custom meta-layer used by build-tiny/ (RPi 3)
│   ├── conf/layer.conf
│   └── recipes-core/
│       └── gateway-init/       # BusyBox init scripts for networking, DHCP, ser2net, and ttyd
├── restore.sh                  # Automated workspace setup script for new build machines
└── README.md                   # Architecture, configuration, and build documentation
```

---

## How the Gateway Services Work

Both builds strip out desktop, multimedia, and heavy `systemd` overhead in favor of **BusyBox `init`**, selective kernel driver modules (instead of the full `kernel-modules` meta-package), and two core console services: **`ser2net`** and **`ttyd`**.

### 1. `ser2net` (Serial-to-Network Proxy)
* **Purpose:** Exposes physical UART / USB-to-Serial interfaces on the Raspberry Pi (`/dev/ttyS0`, `/dev/ttyAMA0`, or `/dev/ttyUSB0`) directly over raw TCP sockets.
* **How it works:**
  * Uses `ser2net` 4.x YAML configuration (`/etc/ser2net/ser2net.yaml`).
  * Listens on TCP port **2000** (or the port defined in `ser2net.yaml`) and binds to the target serial device at `115200 8N1` with `nobreak` and `local` options enabled.
  * Any client connecting via `telnet <pi-ip> 2000` or `nc <pi-ip> 2000` gets direct, bidirectional serial console access to the connected server/BMC.
  * **Where it is configured:**
    * **Raspberry Pi 4 (`build/`):** `meta-raspberrypi/recipes-core/initscripts/` (`ser2net.init` + `ser2net.yaml`)
    * **Raspberry Pi 3 (`build/`):** `meta-raspberrypi/recipes-core/initscripts/` (`ser2net.init` + `ser2net.yaml`)
    * **Raspberry Pi 3 (`build-tiny/`):** `meta-rpi-gateway/recipes-core/gateway-init/` (`ser2net` + `ser2net.yaml`)

### 2. `ttyd` (Web-Based Terminal over HTTP/WebSocket)
* **Purpose:** Provides an interactive browser-based terminal (`xterm.js` over WebSockets) without requiring SSH or Telnet clients on the operator's machine.
* **How it works:**
  * Started automatically at boot as a background daemon (`ttyd-serial.init` in `build/` or `ttyd` in `build-tiny/`).
  * Listens on HTTP port **8080|8081|8082** (`http://<pi-ip>:8080`) and spawns a shell (`/bin/sh`) or direct serial/telnet bridge (`stty -echo raw; exec nc 127.0.0.1 2000`) when a browser connects.
  * Backed by `libwebsockets` and `json-c` for low memory usage and fast rendering.

### 3. Boot, Init & Networking (`meta-rpi-gateway`)
* **Init Manager:** Configured with BusyBox `init` (`VIRTUAL-RUNTIME_init_manager = "busybox"`) instead of `systemd`, keeping the compressed Raspberry Pi 3 rootfs image around **~22 MB**.
* **Network Startup:** `/etc/init.d/gateway-net` brings up `lo` and `eth0` at boot and launches BusyBox `udhcpc` using `/usr/share/udhcpc/default.script` to acquire an IPv4 address via DHCP.

---
## Build Targets & Image Sizes

| Target Hardware | `MACHINE` | Build Directory | Custom Layer / Overlay | Init System | Kernel Modules | Compressed Size (`.wic.bz2`) | Uncompressed Size (`.wic`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Raspberry Pi 4** | `raspberrypi4-64` | `build/` | `meta-raspberrypi` (`initscripts`) | BusyBox `init` | Selective driver packages | ~24 MB | `198.40` MB |
| **Raspberry Pi 3** | `raspberrypi3-64` | `build/` | `meta-raspberrypi` (`initscripts`) | BusyBox `init` | Selective driver packages | ~24 MB | `240.0` MB |
| **Raspberry Pi 3** | `raspberrypi3-64` | `build-tiny/` | `meta-rpi-gateway` | BusyBox `init` | Selective driver packages | ~22 MB | `177.60` MB |
### Checking Image Sizes After a Build

## Supported Yocto / Poky Versions & Layer Compatibility

This repository uses the modern Yocto `bitbake-setup` directory layout (`openembedded-core`, `bitbake`, `meta-openembedded`, and `meta-raspberrypi`).

| Yocto Release | Poky / OE-Core Series | `LAYERSERIES_COMPAT` | Compatibility Notes |
| :--- | :--- | :--- | :--- |
| **Scarthgap (5.0 LTS)** | `scarthgap` | `scarthgap` | Long-Term Support release; update `LAYERSERIES_COMPAT` in `meta-rpi-gateway/conf/layer.conf` to `scarthgap`. |
| **Styhead (5.1)** | `styhead` | `styhead` | Supported when all upstream layers are checked out on the `styhead` branch. |
| **Walnascar (5.2)** | `walnascar` | `walnascar` | Supported; includes `ser2net` 4.x YAML support and `ttyd` in `meta-oe`. |
| **Whinlatter / Master** | `whinlatter` / `master` | `whinlatter` | Primary development baseline used to build and test these configurations. |

> **Using a Different Poky / OE-Core Branch:** Ensure `openembedded-core`, `meta-openembedded`, and `meta-raspberrypi` are all checked out to the same release branch, and update `LAYERSERIES_COMPAT_meta-rpi-gateway` in `meta-rpi-gateway/conf/layer.conf` to match that release codename.

---

## Step 1: Setting Up a New Build Machine (Ubuntu / Debian)

1. **Install required Yocto host packages:**
   ```bash
   sudo apt-get update && sudo apt-get install -y \
     gawk wget git diffstat unzip texinfo gcc build-essential \
     chrpath socat cpio python3 python3-pip python3-pexpect \
     xz-utils debianutils iputils-ping python3-git python3-jinja2 \
     libegl1-mesa libsdl1.2-dev pylint xterm python3-subunit \
     mesa-common-dev zstd liblz4-tool file locales
   sudo locale-gen en_US.UTF-8
   ```

2. **Clone `BMC-Manager` and restore the workspace:**
   ```bash
   git clone https://github.com/Adithya-s2005/BMC-Manager.git
   cd BMC-Manager
   chmod +x restore.sh
   ./restore.sh
   ```
   * By default, `restore.sh` creates the Yocto workspace at `$HOME/rpi-yocto` (with the build root at `$HOME/rpi-yocto/bitbake-builds/sysOS`), places `meta-raspberrypi` at `$HOME/rpi-yocto/meta-raspberrypi` to match `bblayers.conf`, overlays your custom `initscripts` and `meta-rpi-gateway` layer, and copies both `build/` and `build-tiny/` configurations.
   * To install into a custom directory instead, pass the target path: `./restore.sh /opt/rpi-yocto`.

---

## Step 2: Building for Each Raspberry Pi Target

### Raspberry Pi 4 (`build/` — `raspberrypi4-64`)
Uses `configs/build/` and the `meta-raspberrypi/recipes-core/initscripts` overlay.
The build contains the internal uart `ttyS*` make sure to edit the `ser2net.yaml` according to the available uart.
1. **Initialize the `build` environment:**
   ```bash
   cd ~/rpi-yocto/bitbake-builds/sysOS
   source layers/openembedded-core/oe-init-build-env build
   ```
2. **Verify `MACHINE` in `conf/local.conf`:**
   Ensure `MACHINE ?= "raspberrypi4-64"` is set (already preconfigured in `configs/build/local.conf`).
3. **Run the BitBake build:**
   ```bash
   bitbake core-image-minimal
   ```
4. **Output SD card image:**
   ```text
   ~/rpi-yocto/bitbake-builds/sysOS/build/tmp/deploy/images/raspberrypi4-64/core-image-minimal-raspberrypi4-64.rootfs.wic.bz2
   ```

---
### Raspberry Pi 3 (`build/` — `raspberrypi3-64`)
Uses `configs/build/` and the `meta-raspberrypi/recipes-core/initscripts` overlay.
The build contains the internal uart `ttyS0` and external uart `ttyUSB*`(USB0). make sure to edit the `ser2net.yaml` according to the available uart.
1. **Initialize the `build` environment:**
   ```bash
   cd ~/rpi-yocto/bitbake-builds/sysOS
   source layers/openembedded-core/oe-init-build-env build
   ```
2. **Verify `MACHINE` in `conf/local.conf`:**
   Ensure `MACHINE ?= "raspberrypi3-64"` is set (already preconfigured in `configs/build/local.conf`).
3. **Run the BitBake build:**
   ```bash
   MACHINE="raspberrypi3-64" bitbake core-image-minimal
   ```
4. **Output SD card image:**
   ```text
   ~/rpi-yocto/bitbake-builds/sysOS/build/tmp/deploy/images/raspberrypi3-64/core-image-minimal-raspberrypi3-64.rootfs.wic.bz2
   ```

---

### Raspberry Pi 3 (`build-tiny/` — `raspberrypi3-64`)
Uses `configs/build-tiny/` and the standalone `meta-rpi-gateway` layer (BusyBox `init`, selective kernel drivers, ~22 MB image).
This has configured with only the `ttyS0` , `USB` kernel are not loaded. make sure to edit the `ser2net.yaml` according to the available uart.

1. **Initialize the `build-tiny` environment:**
   ```bash
   cd ~/rpi-yocto/bitbake-builds/sysOS
   source layers/openembedded-core/oe-init-build-env build-tiny
   ```
2. **Verify `MACHINE` in `conf/local.conf`:**
   Ensure `MACHINE ?= "raspberrypi3-64"` is set (already preconfigured in `configs/build-tiny/local.conf`).
3. **Run the BitBake build:**
   ```bash
   MACHINE="raspberrypi3-64" bitbake core-image-minimal
   ```
4. **Output SD card image:**
   ```text
   ~/rpi-yocto/bitbake-builds/sysOS/build-tiny/tmp/deploy/images/raspberrypi3-64/core-image-minimal-raspberrypi3-64.rootfs.wic.bz2
   ```

---
## Step 3: Flashing to SD Card & Connecting

1. **Write the `.wic.bz2` image to a microSD card** (using Raspberry Pi Imager, balenaEtcher, or `dd` on Linux):
   ```bash
   # Example for Raspberry Pi 3 (replace /dev/sdX with your actual SD card device)
   bzcat core-image-minimal-raspberrypi3-64.rootfs.wic.bz2 | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
   ```
2. **Boot the Raspberry Pi** with Ethernet connected `ip a` obtains an IP address (`<PI_IP>`).
3. **Access the console services:**
   * **Web Terminal (`ttyd`):** Open `http://<PI_IP>:8080` in a browser.
   * **Serial-to-TCP Proxy (`ser2net`):** Connect via `telnet <PI_IP> 2000` or `nc <PI_IP> 2000`.
