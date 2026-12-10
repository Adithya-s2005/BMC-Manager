do_install:append() {
    cat << 'INITTAB' >> ${D}${sysconfdir}/inittab

# Gateway services managed directly by BusyBox init
::sysinit:/bin/mkdir -p /run/lock /var/lock /var/run
::sysinit:/sbin/ip link set lo up
::sysinit:/sbin/ip link set eth0 up
::respawn:/sbin/udhcpc -f -R -i eth0 -s /usr/share/udhcpc/default.script
::respawn:/usr/sbin/ser2net -d -c /etc/ser2net/ser2net.yaml
::respawn:/usr/bin/ttyd -p 8080 login
INITTAB
}
