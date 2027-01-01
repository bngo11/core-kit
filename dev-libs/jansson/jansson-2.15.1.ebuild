# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="C library for encoding, decoding and manipulating JSON data"
HOMEPAGE="https://www.digip.org/jansson/"
SRC_URI="https://github.com/akheron/jansson/releases/download/v2.15.1/jansson-2.15.1.tar.bz2 -> jansson-2.15.1.tar.bz2"

LICENSE="MIT"
SLOT="0/4"
KEYWORDS="*"
IUSE="doc static-libs"

BDEPEND="doc? ( dev-python/sphinx )"

src_configure() {
	export CLANG_FORMAT=false
	econf $(use_enable static-libs static)
}

src_compile() {
	default
	if use doc; then
		emake html
		HTML_DOCS=( doc/_build/html/. )
	fi
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}