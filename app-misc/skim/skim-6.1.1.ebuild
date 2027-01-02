# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit cargo

DESCRIPTION="Fuzzy Finder in rust!"
HOMEPAGE="https://github.com/lotabout/skim"
SRC_URI="https://github.com/lotabout/skim/tarball/f83e3f69583e66eabcbb9375a50b7209d7eda76c -> skim-6.1.1-f83e3f6.tar.gz
https://direct.funtoo.org/ca/28/da/ca28da1c0f2841ab3102a49a45a8229ad50fe2a0d2a0ee8d24a4c06ce7720d796110312fa6054bb679320fcb37a485ca3e8ed3d0593bcf3e9fddfc0cedbfdb12 -> skim-6.1.1-funtoo-crates-bundle-8087f4a094e62033e9188fc3d3941a1c83ca6419c8b0c495475d5011701dfa934b1e8cd3ea0e913f1592534062d50ad460a0aee91de0af405905fbcba6fd6ecb.tar.gz"

LICENSE="Apache-2.0 MIT MPL-2.0 Unlicense"
SLOT="0"
KEYWORDS="*"
IUSE="tmux vim"

RDEPEND="
	tmux? ( app-misc/tmux )
	vim? ( || ( app-editors/vim app-editors/gvim ) )
"
BDEPEND="virtual/rust"

QA_FLAGS_IGNORED="usr/bin/sk"

src_unpack() {
	cargo_src_unpack
	rm -rf ${S}
	mv ${WORKDIR}/lotabout-skim-* ${S} || die
}

src_install() {
	# prevent cargo_src_install() blowing up on man installation
	mv man manpages || die

	cargo_src_install
	dodoc CHANGELOG.md README.md
	doman manpages/man1/*

	use tmux && dobin bin/sk-tmux

	if use vim; then
		insinto /usr/share/vim/vimfiles/plugin
		doins plugin/skim.vim
	fi

	# install bash/zsh completion and keybindings
	# since provided completions override a lot of commands, install to /usr/share
	insinto /usr/share/${PN}
	doins shell/{*.bash,*.zsh}
}