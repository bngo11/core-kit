# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit libtool

DESCRIPTION="Pipeline manipulation library"
HOMEPAGE="https://libpipeline.nongnu.org/"
SRC_URI="https://download.savannah.nongnu.org/releases/libpipeline/libpipeline-1.5.8.tar.gz -> libpipeline-1.5.8.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="*"
IUSE="test"
RESTRICT="!test? ( test )"

DEPEND="test? ( dev-libs/check )"
BDEPEND="virtual/pkgconfig"

src_prepare() {
	default
	elibtoolize
}

src_install() {
	default
	find "${ED}" -type f -name "*.la" -delete || die
}