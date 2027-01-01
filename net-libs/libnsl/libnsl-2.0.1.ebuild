# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit preserve-libs

DESCRIPTION="Public client interface for NIS(YP) in a IPv6 ready version"
HOMEPAGE="https://github.com/thkukuk/libnsl"
SRC_URI="https://github.com/thkukuk/libnsl/releases/download/v2.0.1/libnsl-2.0.1.tar.xz -> libnsl-2.0.1.tar.xz"

LICENSE="LGPL-2.1+ BSD"
SLOT="0/3"
KEYWORDS="*"
IUSE="static-libs"

DEPEND=">=net-libs/libtirpc-1.2.0:="
RDEPEND="${DEPEND}
	!<sys-libs/glibc-2.26
"

src_configure() {
	econf 		--enable-shared 		$(use_enable static-libs static)
}

src_install() {
	default
	find "${ED}" -type f -name '*.la' -delete || die
}

pkg_preinst() {
	preserve_old_lib /usr/$(get_libdir)/libnsl.so.2
}

pkg_postinst() {
	preserve_old_lib_notify /usr/$(get_libdir)/libnsl.so.2
}