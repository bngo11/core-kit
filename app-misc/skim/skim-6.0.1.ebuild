# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit cargo

DESCRIPTION="Fuzzy Finder in rust!"
HOMEPAGE="https://github.com/lotabout/skim"
SRC_URI="https://github.com/lotabout/skim/tarball/e0620bb1da63a6329f58c38efecae04d3f6acccb -> skim-6.0.1-e0620bb.tar.gz
https://direct.funtoo.org/88/7e/a4/887ea4545c585d9344adfed40916db518285b4478a433e80016655465538455da537170fc28416153d135456481bf2ec7e7d8ca6fcad4a5e167ee20c52692377 -> skim-6.0.1-funtoo-crates-bundle-980f80795d2f9ec5daed90c0ac8f0bf1cf23ea2299c4f2ee5dd08d3eb2a2ad19c073c59dc59ebd583006e62aa187f29b0411e9fc905be325f079f048005a4a5f.tar.gz"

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