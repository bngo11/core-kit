# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit dinit meson pam

DESCRIPTION="User service manager and session tracker for dinit and runit"
HOMEPAGE="https://github.com/chimera-linux/turnstile"
SRC_URI="https://github.com/chimera-linux/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="*"
IUSE="+dinit man runit"
REQUIRED_USE="|| ( dinit runit )"

DEPEND="
	sys-libs/pam
"
RDEPEND="${DEPEND}
	dinit? ( sys-apps/dinit )
"
BDEPEND="
	virtual/pkgconfig
	man? ( app-text/scdoc )
"

src_configure() {
	local emesonargs=(
		$(meson_feature dinit)
		$(meson_feature runit)
		$(meson_use man)
		# Chimera-style: turnstile owns XDG_RUNTIME_DIR (paired with patched elogind)
		-Dmanage_rundir=true
		-Dpam_moddir="$(getpam_mod_dir)"
		-Dpamdir=/etc/pam.d
	)

	meson_src_configure
}

src_install() {
	meson_src_install

	if use dinit; then
		# Move upstream /etc/dinit.d/turnstiled to Chimera-style /usr/lib/dinit.d
		dinit_doservice "${ED}/etc/dinit.d/turnstiled"
		rm -rf "${ED}/etc/dinit.d" || die "Failed to remove /etc/dinit.d"
		dinit_enable turnstiled
	fi

	insinto /usr/lib/tmpfiles.d
	newins "${FILESDIR}"/turnstile.tmpfiles turnstile.conf

	keepdir /var/lib/turnstiled/linger
}
