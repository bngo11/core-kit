# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="A somewhat comprehensive collection of Linux man pages"
HOMEPAGE="https://www.kernel.org/doc/man-pages/"
SRC_URI="https://www.kernel.org/pub/linux/docs/man-pages/man-pages-6.21.1.tar.xz -> man-pages-6.21.1.tar.xz
"

LICENSE="man-pages GPL-2+ BSD"
SLOT="0"
KEYWORDS="*"
RESTRICT="binchecks"

RDEPEND="
	virtual/man
	!<sys-apps/keyutils-1.5.9-r4
	!<dev-libs/libbsd-0.8.3-r1
"
PDEPEND="sys-apps/man-pages-posix"

src_prepare() {
	default
	# Installed by sys-apps/shadow and sys-libs/libxcrypt
	rm -f man/man5/passwd.5 man5/passwd.5 man/man3/crypt.3 man/man3/crypt_r.3 || die
}

src_configure() {
	export prefix="${EPREFIX}/usr"
}

src_compile() {
	emake -R
}

src_install() {
	emake -R DESTDIR="${D}" prefix="${EPREFIX}/usr" install
	dodoc README Changes*
}