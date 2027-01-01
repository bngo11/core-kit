# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="pkg-config compatible replacement with no dependencies other than C99"
HOMEPAGE="https://github.com/pkgconf/pkgconf"
SRC_URI="https://distfiles.ariadne.space/pkgconf/pkgconf-3.0.12.tar.xz -> pkgconf-3.0.12.tar.xz
"

LICENSE="ISC"
SLOT="0/8"
KEYWORDS="*"
IUSE="+native-symlinks"

RDEPEND="!dev-util/pkgconfig"

src_configure() {
	econf 		--with-system-includedir="${EPREFIX}/usr/include" 		--with-system-libdir="${EPREFIX}/$(get_libdir):${EPREFIX}/usr/$(get_libdir)"
}

src_test() {
	unset PKG_CONFIG_LIBDIR PKG_CONFIG_PATH
	default
}

src_install() {
	default
	if use native-symlinks; then
		dosym pkgconf /usr/bin/pkg-config
		dosym pkgconf.1 /usr/share/man/man1/pkg-config.1
	else
		rm -f "${ED}"/usr/bin/pkgconf || die
	fi
	find "${ED}" -type f -name '*.la' -delete || die
}