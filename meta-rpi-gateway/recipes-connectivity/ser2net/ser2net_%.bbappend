FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://ser2net.yaml"

do_install:append() {
    install -d ${D}${sysconfdir}/ser2net
    install -m 0644 ${UNPACKDIR}/ser2net.yaml ${D}${sysconfdir}/ser2net/ser2net.yaml
}

FILES:${PN} += "${sysconfdir}/ser2net/ser2net.yaml"
