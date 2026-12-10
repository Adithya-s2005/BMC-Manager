SUMMARY = "SysV/BusyBox init scripts for eth0 DHCP, ser2net, and ttyd in poky-tiny"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = " \
    file://gateway-net \
    file://ser2net \
    file://ttyd \
    file://ser2net.yaml \
"

do_install() {
    install -d ${D}${sysconfdir}/init.d
    install -m 0755 ${UNPACKDIR}/gateway-net ${D}${sysconfdir}/init.d/gateway-net
    install -m 0755 ${UNPACKDIR}/ser2net ${D}${sysconfdir}/init.d/ser2net
    install -m 0755 ${UNPACKDIR}/ttyd ${D}${sysconfdir}/init.d/ttyd

    install -d ${D}${sysconfdir}/ser2net
    install -m 0644 ${UNPACKDIR}/ser2net.yaml ${D}${sysconfdir}/ser2net/ser2net.yaml

    install -d ${D}${sysconfdir}/rcS.d
    ln -sf ../init.d/gateway-net ${D}${sysconfdir}/rcS.d/S40gateway-net
    ln -sf ../init.d/ser2net ${D}${sysconfdir}/rcS.d/S90ser2net
    ln -sf ../init.d/ttyd ${D}${sysconfdir}/rcS.d/S95ttyd
}

FILES:${PN} = " \
    ${sysconfdir}/init.d/gateway-net \
    ${sysconfdir}/init.d/ser2net \
    ${sysconfdir}/init.d/ttyd \
    ${sysconfdir}/ser2net/ser2net.yaml \
    ${sysconfdir}/rcS.d/S40gateway-net \
    ${sysconfdir}/rcS.d/S90ser2net \
    ${sysconfdir}/rcS.d/S95ttyd \
"
