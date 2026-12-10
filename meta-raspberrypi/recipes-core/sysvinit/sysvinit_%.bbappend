do_install:append() {
    if [ -f "${D}${sysconfdir}/init.d/rcS" ] && ! grep -q "udhcpc.eth0.pid" "${D}${sysconfdir}/init.d/rcS"; then
        awk '
        /exec \/etc\/init\.d\/rc S/ && !done {
            print "for i in 1 2 3 4 5; do"
            print "    [ -d /sys/class/net/eth0 ] && break"
            print "    sleep 1"
            print "done"
            print "ip link set lo up"
            print "ip link set eth0 up"
            print "udhcpc -b -R -i eth0 -p /var/run/udhcpc.eth0.pid"
            print ""
            done=1
        }
        { print }
        ' "${D}${sysconfdir}/init.d/rcS" > "${D}${sysconfdir}/init.d/rcS.new"
        mv "${D}${sysconfdir}/init.d/rcS.new" "${D}${sysconfdir}/init.d/rcS"
        chmod 0755 "${D}${sysconfdir}/init.d/rcS"
    fi
}
