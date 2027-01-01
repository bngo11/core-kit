# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic toolchain-funcs

DESCRIPTION="Handy console-based calculator utility"
HOMEPAGE="https://www.gnu.org/software/bc/bc.html"
SRC_URI="https://ftp.gnu.org/gnu/bc/bc-1.08.2.tar.gz -> bc-1.08.2.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="*"
IUSE="libedit readline static"

RDEPEND="
	!readline? ( libedit? ( dev-libs/libedit:= ) )
	readline? (
		sys-libs/readline:=
		sys-libs/ncurses:=
	)
"
DEPEND="${RDEPEND}"
BDEPEND="
	sys-devel/flex
	virtual/yacc
"

src_configure() {
	local myconf=(
		$(use_with readline)
	)
	if use readline; then
		myconf+=( --without-libedit )
	else
		myconf+=( $(use_with libedit) )
	fi
	use static && append-ldflags -static
	use libedit && append-flags -fcommon
	econf "${myconf[@]}"
}

src_compile() {
	emake AR="$(tc-getAR)"
}