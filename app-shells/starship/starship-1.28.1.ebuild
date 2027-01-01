# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit cargo

DESCRIPTION="The minimal, blazing-fast, and infinitely customizable prompt for any shell"
HOMEPAGE="https://github.com/starship/starship"
SRC_URI="https://github.com/starship/starship/tarball/1a977e66e96ecce82675f39c381523976bbbf6aa -> starship-1.28.1-1a977e6.tar.gz
https://direct.funtoo.org/94/af/75/94af75cf9645d7ba0384418bc056b27f3d36f20f9e66ff855ec416703a76078cebd5a8a856bf860443cb24d65d2784077166e68ae83e55595cc0d49f167b7d52 -> starship-1.28.1-funtoo-crates-bundle-269bfed8c90f015cd0b8d3ee65f58e12782434fb149d3a28e53072da328d1be03fc6c2434dd4b14744c2922c27a4d896275e27cb4de2a55224e6899ef401e179.tar.gz"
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