# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit libtool usr-ldscript

DESCRIPTION="Access control list utilities, libraries, and headers"
HOMEPAGE="https://savannah.nongnu.org/projects/acl"
SRC_URI="https://download.savannah.nongnu.org/releases/acl/acl-2.4.0.tar.xz -> acl-2.4.0.tar.xz
"

LICENSE="LGPL-2.1+ GPL-2"
SLOT="0"
KEYWORDS="*"
IUSE="nls static-libs"

DEPEND="sys-apps/attr"
RDEPEND="${DEPEND}"
BDEPEND="nls? ( sys-devel/gettext )"

src_prepare() {
	default
	elibtoolize
}

src_configure() {
	econf 		--bindir="${EPREFIX}"/bin 		--libexecdir="${EPREFIX}"/usr/$(get_libdir) 		--enable-shared 		$(use_enable static-libs static) 		$(use_enable nls)
}

src_install() {
	default
	gen_usr_ldscript -a acl
	if ! use static-libs; then
		find "${ED}" -name '*.la' -delete || die
	fi
}