# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools flag-o-matic

DESCRIPTION="Parse Options - Command line parser"
HOMEPAGE="https://github.com/rpm-software-management/popt"
SRC_URI="https://github.com/rpm-software-management/popt/tarball/916e61045d268f7e37ade5ec047eb77e8299e6ad -> popt-1.19-916e610.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="*"
IUSE="nls static-libs"

RDEPEND="nls? ( >=virtual/libintl-0-r1 )"
DEPEND="${RDEPEND}"
BDEPEND="nls? ( >=sys-devel/gettext-0.19.8 )"

post_src_unpack() {
	if [ ! -d "${S}" ]; then
		mv "${WORKDIR}"/rpm-software-management-* "${S}" || die
	fi
}

src_prepare() {
	default
	sed -i -e 's:lt-test1:test1:' tests/testit.sh || die
	eautoreconf
}

src_configure() {
	append-ldflags $(test-flags-CCLD -Wl,--undefined-version)
	econf 		--disable-werror 		$(use_enable static-libs static) 		$(use_enable nls)
}

src_install() {
	default
	find "${ED}" -type f -name "*.la" -delete || die
}