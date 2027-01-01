# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit libtool

DESCRIPTION="Library for manipulating Unicode and C strings according to Unicode standard"
HOMEPAGE="https://www.gnu.org/software/libunistring/"
SRC_URI="https://ftp.gnu.org/gnu/libunistring/libunistring-1.5.tar.xz -> libunistring-1.5.tar.xz
"

LICENSE="|| ( LGPL-3+ GPL-2+ ) || ( FDL-1.2 GPL-3+ )"
SLOT="0/5"
KEYWORDS="*"
IUSE="doc static-libs"

src_prepare() {
	default
	elibtoolize
}

src_configure() {
	econf $(use_enable static-libs static)
}

src_install() {
	default
	if use doc; then
		docinto html
		dodoc doc/*.html
		doinfo doc/*.info
	else
		rm -rf "${ED}"/usr/share/doc/${PF}/libunistring*.html "${ED}"/usr/share/info || die
	fi
	find "${ED}" -name '*.la' -delete || die
}