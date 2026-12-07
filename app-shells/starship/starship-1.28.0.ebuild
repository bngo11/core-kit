# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit cargo

DESCRIPTION="The minimal, blazing-fast, and infinitely customizable prompt for any shell"
HOMEPAGE="https://github.com/starship/starship"
SRC_URI="https://github.com/starship/starship/tarball/ba231256ab937d08262f9081103eae88081d343f -> starship-1.28.0-ba23125.tar.gz
https://direct.funtoo.org/7a/a6/44/7aa644a43d79e47d3f0fb310b1e5ec41e81339bab39276603aafb5ad700bd23300507de8a9fbf24530b60c9bbfe90865651847546a3c452a14e254b016d49f89 -> starship-1.28.0-funtoo-crates-bundle-7389781149487b76f8e8f083f01b79045ee53a65b548f9aec7689ae2e16a6f77c818476ad940e682a4e1c64c3b1e9a92bf449cf976b838acf861edc312c95b28.tar.gz"
LICENSE="ISC"
SLOT="0"
KEYWORDS="*"
IUSE="libressl"

DEPEND="
	libressl? ( dev-libs/libressl:0= )
	!libressl? ( dev-libs/openssl:0= )
	sys-libs/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="virtual/rust"

DOCS="docs/README.md"

src_unpack() {
	cargo_src_unpack
	rm -rf ${S}
	mv ${WORKDIR}/starship-starship-* ${S} || die
}

src_install() {
	dobin target/release/${PN}
	default
}

pkg_postinst() {
	echo
	elog "Thanks for installing starship."
	elog "For better experience, it's suggested to install some Powerline font."
	elog "You can get some from https://github.com/powerline/fonts"
	echo
}