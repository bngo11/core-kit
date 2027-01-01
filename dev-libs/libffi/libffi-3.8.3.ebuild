# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit libtool preserve-libs

DESCRIPTION="Portable, high level programming interface to various calling conventions"
HOMEPAGE="https://sourceware.org/libffi/"
SRC_URI="https://github.com/libffi/libffi/releases/download/v3.8.3/libffi-3.8.3.tar.gz -> libffi-3.8.3.tar.gz"

LICENSE="MIT"
SLOT="0/8"
KEYWORDS="*"
IUSE="debug +exec-static-trampoline pax-kernel static-libs test"
RESTRICT="!test? ( test )"

BDEPEND="test? ( dev-util/dejagnu )"

src_prepare() {
	default
	elibtoolize
}

src_configure() {
	econf 		--includedir="${EPREFIX}"/usr/$(get_libdir)/${PN}/include 		--disable-multi-os-directory 		--with-pic 		$(use_enable static-libs static) 		$(use_enable exec-static-trampoline exec-static-tramp) 		$(use_enable pax-kernel pax_emutramp) 		$(use_enable debug)
}

src_test() {
	emake -Onone check
}

src_install() {
	default
	find "${ED}" -name "*.la" -delete || die
}

pkg_preinst() {
	preserve_old_lib /usr/$(get_libdir)/libffi.so.7
}

pkg_postinst() {
	preserve_old_lib_notify /usr/$(get_libdir)/libffi.so.7
}