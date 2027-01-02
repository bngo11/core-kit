# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit dinit

DESCRIPTION="Funtoo's networking scripts with dinit and OpenRC support"
HOMEPAGE="http://www.funtoo.org/Networking"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="*"
IUSE="dinit +openrc"

SRC_URI="https://github.com/funtoo/corenetwork/tarball/87aff581398eba1f63bc38a3ea1dfac61eb34191 -> corenetwork-1.8.0-87aff58.tar.gz"
S="${WORKDIR}/funtoo-corenetwork-87aff58"

RDEPEND="
	sys-apps/iproute2
	dinit? (
		app-shells/bash
		sys-apps/dinit
		sys-apps/gentoo-functions
	)
	openrc? (
		sys-apps/openrc
		!<=sys-apps/openrc-0.12.4-r4
	)
"

src_install() {
	if use openrc; then
		exeinto /etc/init.d
		doexe init.d/{netif.tmpl,net.lo}
	fi

	# Shared network interface templates (/etc/netif.d/*)
	insinto /etc/netif.d
	insopts -m 0644
	doins netif.d/*

	# Chimera-style dinit support (/usr/lib/dinit.d/netif@ + runner + dep generator)
	# Prepare netif-lib from upstream netif.tmpl so all templates work without OpenRC
	sed \
		-e '1s|^#!/sbin/openrc-run|# sourced by /usr/libexec/dinit/netif-run|' \
		-e 's|if \[ -e /etc/init.d/\$1 \]; then|if [ -e /etc/init.d/$1 ] || [ -e /etc/conf.d/$1 ] || [ "${1#netif.}" != "$1" ]; then|' \
		init.d/netif.tmpl > "${T}"/netif-lib || die

	insinto "$(dinit_get_scriptdir)"
	insopts -m 0644
	doins "${T}"/netif-lib

	dinit_doscript "${FILESDIR}"/netif-run
	dinit_doservice "${FILESDIR}"/netif@

	dosbin "${FILESDIR}"/corenetwork-dinit-gen
}

pkg_postinst() {
	if use dinit; then
		elog "To enable a standalone interface (configured in /etc/conf.d/netif.<iface>):"
		elog "  dinitctl enable netif@eth0"
		elog "For stacked interfaces (VLANs, bridges, bonds, macvlan, OVS), run:"
		elog "  corenetwork-dinit-gen"
		elog "to generate static dependency units in /etc/dinit.d/."
	fi
}
