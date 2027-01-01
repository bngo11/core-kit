# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="A set of tools that use the proc filesystem"
HOMEPAGE="http://psmisc.sourceforge.net/ https://gitlab.com/psmisc/psmisc"
SRC_URI="https://downloads.sourceforge.net/psmisc/psmisc-23.7.tar.xz -> psmisc-23.7.tar.xz"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="*"
IUSE="apparmor nls selinux test X"
RESTRICT="!test? ( test )"

RDEPEND="
	>=sys-libs/ncurses-5.7-r7:=
	apparmor? ( sys-libs/libapparmor )
	nls? ( virtual/libintl )
	selinux? ( sys-libs/libselinux )
"
DEPEND="${RDEPEND}"
BDEPEND="
	>=sys-devel/libtool-2.2.6b
	nls? ( sys-devel/gettext )
	test? ( dev-util/dejagnu )
"

DOCS=( AUTHORS ChangeLog NEWS README )

src_configure() {
	local myeconfargs=(
		--disable-harden-flags
		--enable-ipv6
		$(use_enable apparmor)
		$(use_enable nls)
		$(use_enable selinux)
	)
	econf "${myeconfargs[@]}"
}

src_install() {
	default
	use X || rm -f "${ED}"/usr/bin/pstree.x11
	[[ -s ${ED}/usr/bin/peekfd ]] || rm -f "${ED}"/usr/bin/peekfd
	[[ -e ${ED}/usr/bin/peekfd ]] || rm -f "${ED}"/usr/share/man/man1/peekfd.1
	dodir /bin
	mv "${ED}"/usr/bin/*fuser "${ED}"/bin || die
}