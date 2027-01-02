# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit dinit meson

DESCRIPTION="System settings D-Bus service (hostnamed, localed, timedated)"
HOMEPAGE="https://gitlab.com/postmarketOS/openrc-settingsd"
SRC_URI="https://gitlab.com/postmarketOS/${PN}/-/archive/v${PV}/${PN}-v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}-v${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="*"
IUSE="dinit +openrc"

COMMON_DEPEND="
	>=dev-libs/glib-2.30:2
	sys-apps/dbus
	sys-auth/polkit
	openrc? ( sys-apps/openrc:= )
"
RDEPEND="${COMMON_DEPEND}
	sys-auth/nss-myhostname
"
DEPEND="${COMMON_DEPEND}"
BDEPEND="
	dev-util/gdbus-codegen
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		$(meson_feature openrc)
		-Dhostname-style="$(usex openrc gentoo default)"
		-Dlocale-style="$(usex openrc gentoo default)"
		-Denv-update="$(usex openrc /usr/sbin/env-update '')"
	)

	meson_src_configure
}

src_install() {
	meson_src_install

	# Upstream meson installs the OpenRC script with 0644
	if [[ -f "${ED}/etc/init.d/openrc-settingsd" ]]; then
		if use openrc; then
			fperms 0755 /etc/init.d/openrc-settingsd
		else
			rm -f "${ED}/etc/init.d/openrc-settingsd" "${ED}/etc/conf.d/openrc-settingsd" || die
		fi
	fi

	# Always install the Chimera-style dinit service (enabled via dbus/gdm or boot.d)
	dinit_newservice "${FILESDIR}"/openrc-settingsd.dinit openrc-settingsd

	insinto /usr/lib/tmpfiles.d
	newins "${FILESDIR}"/openrc-settingsd.tmpfiles openrc-settingsd.conf
}
