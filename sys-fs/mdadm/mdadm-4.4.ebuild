# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic systemd toolchain-funcs udev

DESCRIPTION="Tool for running RAID systems - replacement for the raidtools"
HOMEPAGE="https://github.com/md-raid-utilities/mdadm https://git.kernel.org/pub/scm/utils/mdadm/mdadm.git/"
SRC_URI="https://www.kernel.org/pub/linux/utils/raid/mdadm/mdadm-4.4.tar.xz -> mdadm-4.4.tar.xz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="*"
IUSE="static systemd +udev"
REQUIRED_USE="static? ( !udev )"
RESTRICT="test"

BDEPEND="virtual/pkgconfig"
DEPEND="udev? ( virtual/libudev:= )"
RDEPEND="${DEPEND}
	>=sys-apps/util-linux-2.16
"

mdadm_emake() {
	local args=(
		PKG_CONFIG="$(tc-getPKG_CONFIG)"
		CC="$(tc-getCC)"
		CWFLAGS="-Wall -fPIE"
		CXFLAGS="${CFLAGS}"
		LDFLAGS="${LDFLAGS}"
		UDEVDIR="$(get_udevdir)"
		SYSTEMD_DIR="$(systemd_get_systemunitdir)"
		COROSYNC="-DNO_COROSYNC"
		DLM="-DNO_DLM"
		STRIP=
		"$@"
	)
	emake "${args[@]}"
}

src_compile() {
	use static && append-ldflags -static
	mdadm_emake all
}

src_install() {
	mdadm_emake DESTDIR="${D}" install install-systemd
	dodoc ChangeLog INSTALL TODO README.initramfs ANNOUNCE-*

	insinto /etc
	newins mdadm.conf-example mdadm.conf
	newinitd "${FILESDIR}"/mdadm.rc mdadm
	newconfd "${FILESDIR}"/mdadm.confd mdadm
	newinitd "${FILESDIR}"/mdraid.rc mdraid
	newconfd "${FILESDIR}"/mdraid.confd mdraid
}

pkg_postinst() {
	if ! systemd_is_booted; then
		if [[ -z ${REPLACING_VERSIONS} ]]; then
			elog "If using OpenRC with software RAID, enable mdraid at boot:"
			elog "  rc-update add mdraid boot"
		fi
	fi
}