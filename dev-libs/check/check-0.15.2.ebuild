# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="A unit test framework for C"
HOMEPAGE="https://libcheck.github.io/check/"
SRC_URI="https://github.com/libcheck/check/releases/download/0.15.2/check-0.15.2.tar.gz -> check-0.15.2.tar.gz"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="*"
IUSE="static-libs test"
RESTRICT="!test? ( test )"

DEPEND="
	sys-apps/texinfo
	virtual/pkgconfig
"

pkg_setup() {
	export CPPFLAGS="-DTIMEOUT_TESTS_ENABLED=0 ${CPPFLAGS}"
}

src_configure() {
	econf 		--disable-dependency-tracking 		--disable-subunit 		$(use_enable static-libs static)
}

src_install() {
	default
	rm -f "${ED}/usr/share/doc/${PF}"/COPYING* || die
	find "${ED}" -name "*.la" -delete || die
}