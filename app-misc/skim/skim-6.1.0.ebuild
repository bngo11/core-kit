# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit cargo

DESCRIPTION="Fuzzy Finder in rust!"
HOMEPAGE="https://github.com/lotabout/skim"
SRC_URI="https://github.com/lotabout/skim/tarball/7d4e2e129626684a5e8da0b827f4438198372f14 -> skim-6.1.0-7d4e2e1.tar.gz
https://direct.funtoo.org/58/9f/d5/589fd56e23ab05c246e282aab95146307090016e34ee1ebf9151c06be73ef5c5e8de760c77e66107127c054432160d46e069cee4ba9b868bd5d00575768adc7f -> skim-6.1.0-funtoo-crates-bundle-3224ab9351330d73a7f3b1292f7421a90f9eb27e246c2fc2cc429d48a8f4934a670bf7a782a383cecf0425d8793c3e1913ce123e66a2f8d49d03a6d7cbaa8b6f.tar.gz"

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