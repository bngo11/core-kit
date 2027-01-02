# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit cargo

DESCRIPTION="The minimal, blazing-fast, and infinitely customizable prompt for any shell"
HOMEPAGE="https://github.com/starship/starship"
SRC_URI="https://github.com/starship/starship/tarball/f069a87c8afc870893d1660858b98ff5f6ec9fa4 -> starship-1.28.2-f069a87.tar.gz
https://direct.funtoo.org/aa/89/55/aa89556d15bc8d414e57ffaf9687142101ba4e32aa82bf43c3a36418f4e03b7e5a45f6fcaf4a46446ef238c086a01830e03f447d2a08998c98590ca6ffb7eba0 -> starship-1.28.2-funtoo-crates-bundle-d517259669d6c4d935ef18f4577717fa10bfa670e36665e746221091a8d1bec01f19a20ace8baa9f6b937e68d0da0aa71674b52f810d88bd9aa5b500b87aace7.tar.gz"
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