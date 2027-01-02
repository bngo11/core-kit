# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit dinit meson

DESCRIPTION="Core early-boot and system services for dinit (Chimera-style)"
HOMEPAGE="https://github.com/chimera-linux/dinit-chimera"
SRC_URI="https://github.com/chimera-linux/${PN}/archive/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="*"
IUSE="sysv-utils"

DEPEND="
	sys-apps/kmod
"
RDEPEND="${DEPEND}
	sys-apps/dinit
	sys-apps/util-linux
	virtual/tmpfiles
	virtual/udev
	sysv-utils? (
		!sys-apps/sysvinit
		!sys-apps/openrc[sysv-utils]
	)
"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default

	# dinit binary lives in /usr/bin on Funtoo (separate from /sbin)
	sed -i -e "s|dinit_path = pfx / sbindir / 'dinit'|dinit_path = pfx / bindir / 'dinit'|" \
		meson.build || die "Failed to patch dinit_path in meson.build"

	# Funtoo provides systemd-tmpfiles (or opentmpfiles), not Chimera's sd-tmpfiles
	sed -i -e 's|sd-tmpfiles "$@"|if command -v systemd-tmpfiles >/dev/null 2>\&1; then systemd-tmpfiles "$@"; else tmpfiles "$@"; fi|' \
		early/scripts/tmpfiles.sh || die "Failed to patch tmpfiles.sh"
}

src_configure() {
	local emesonargs=(
		-Ddinit-sulogin-path=/sbin/sulogin
		-Ddefault-path-env=/sbin:/usr/sbin:/bin:/usr/bin
	)

	meson_src_configure
}

src_install() {
	meson_src_install

	# Rename /usr/sbin/init -> /usr/sbin/dinit-init for safe dual-boot with OpenRC
	mv "${ED}/usr/sbin/init" "${ED}/usr/sbin/dinit-init" || die "Failed to rename init wrapper"

	if use sysv-utils; then
		dosym ../usr/sbin/dinit-init /sbin/init
	fi

	# Install udev early-boot helper for early-devd / early-dev-trigger / early-dev-settle
	exeinto /usr/libexec
	doexe "${FILESDIR}"/dinit-devd

	# Install agetty template service and enable tty1-tty6 by default (leaving tty7 for DM)
	dinit_doservice "${FILESDIR}"/getty@
	local n
	for n in 1 2 3 4 5 6; do
		dinit_enable "getty@tty${n}"
	done

	keepdir /etc/dinit
}

pkg_postinst() {
	if ! use sysv-utils; then
		elog "Boot into dinit side-by-side with OpenRC using kernel parameter:"
		elog "  init=/usr/sbin/dinit-init"
		elog "Enable USE=sysv-utils (or mix-ins/no-openrc) to install /sbin/init."
	fi
}
