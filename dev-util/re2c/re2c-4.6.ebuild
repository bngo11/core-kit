# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3+ )

inherit cmake flag-o-matic python-any-r1

DESCRIPTION="Tool for generating C-based recognizers from regular expressions"
HOMEPAGE="https://re2c.org/"
SRC_URI="https://github.com/skvadrik/re2c/releases/download/4.6/re2c-4.6.tar.xz -> re2c-4.6.tar.xz"

LICENSE="public-domain"
SLOT="0"
KEYWORDS="*"
IUSE="test"
RESTRICT="!test? ( test )"

BDEPEND="test? ( ${PYTHON_DEPS} )"

pkg_setup() {
	use test && python-any-r1_pkg_setup
}

src_configure() {
	filter-lto
	local mycmakeargs=(
		-DRE2C_BUILD_TESTS=$(usex test)
	)
	cmake_src_configure
}

src_test() {
	cmake_build check
}

src_install() {
	cmake_src_install
	doman "${BUILD_DIR}"/doc/*.1
	dodoc -r examples
	docompress -x /usr/share/doc/${PF}/examples
}