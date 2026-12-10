FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://ser2net.yaml file://ser2net.init file://ttyd-serial.init"

do_install:append() {
    install -d ${D}${sysconfdir}/ser2net
    install -m 0644 ${UNPACKDIR}/ser2net.yaml ${D}${sysconfdir}/ser2net/ser2net.yaml

    install -d ${D}${sysconfdir}/init.d
    install -m 0755 ${UNPACKDIR}/ser2net.init ${D}${sysconfdir}/init.d/ser2net
    install -m 0755 ${UNPACKDIR}/ttyd-serial.init ${D}${sysconfdir}/init.d/ttyd-serial

    for level in 2 3 4 5; do
        install -d ${D}${sysconfdir}/rc${level}.d
        ln -sf ../init.d/ser2net ${D}${sysconfdir}/rc${level}.d/S90ser2net
        ln -sf ../init.d/ttyd-serial ${D}${sysconfdir}/rc${level}.d/S99ttyd-serial
    done
    for level in 0 1 6; do
        install -d ${D}${sysconfdir}/rc${level}.d
        ln -sf ../init.d/ttyd-serial ${D}${sysconfdir}/rc${level}.d/K01ttyd-serial
        ln -sf ../init.d/ser2net ${D}${sysconfdir}/rc${level}.d/K10ser2net
    done
}
