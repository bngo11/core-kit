# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic

DESCRIPTION="Multi-platform library designed to allow a developer to create robust software"
HOMEPAGE="https://www.jedsoft.org/slang/"
SRC_URI="https://www.jedsoft.org/releases/slang/slang-2.3.3.tar.bz2 -> slang-2.3.3.tar.bz2
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="*"
IUSE="cjk pcre png readline static-libs zlib"

RDEPEND="
	sys-libs/ncurses:=
	cjk? ( >=dev-libs/oniguruma-5.9.5:= )
	pcre? ( >=dev-libs/libpcre-8.33-r1 )
	png? ( >=media-libs/libpng-1.6.10:= )
	readline? ( >=sys-libs/readline-6.2_p5-r1:= )
	zlib? ( >=sys-libs/zlib-1.2.8-r1:= )
"
DEPEND="${RDEPEND}"

PATCHES=(
	"${FILESDIR}"/slang-2.3.1-slsh-libs.patch
)

src_prepare() {
	default
	sed -i -e '/^TERMCAP=/s:=.*:=:' configure || die
	append-flags -fno-strict-aliasing
	filter-lto
}

src_configure() {
	econf 		$(use_with cjk onig) 		$(use_with pcre) 		$(use_with png) 		$(use_with zlib z) 		$(use_with readline)
}

src_compile() {
	emake -j1 elf $(use static-libs && echo static)
	emake -j1 -C slsh slsh
	emake -j1 -C modules
}

src_install() {
	emake -j1 DESTDIR="${D}" install-all $(use static-libs && echo install-static)
	rm -rf "${ED}"/usr/share/doc/{slang,slsh} || die
	dodoc NEWS README *.txt doc/{,internal,text}/*.txt
	docinto html
	dodoc doc/text/*.txt
}