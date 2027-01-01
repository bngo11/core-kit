# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit libtool usr-ldscript

DESCRIPTION="Extended attributes tools"
HOMEPAGE="https://savannah.nongnu.org/projects/attr"
SRC_URI="https://download.savannah.nongnu.org/releases/attr/attr-2.6.0.tar.xz -> attr-2.6.0.tar.xz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="*"
IUSE="debug nls static-libs"

BDEPEND="nls? ( sys-devel/gettext )"

src_prepare() {
	default
	elibtoolize
}

src_configure() {
	econf 		--bindir="${EPREFIX}"/bin 		--libexecdir="${EPREFIX}"/usr/$(get_libdir) 		--enable-shared 		$(use_enable static-libs static) 		$(use_enable nls) 		$(use_enable debug)
}

src_install() {
	default
	gen_usr_ldscript -a attr
	insinto /usr/include/attr
	newins "${FILESDIR}"/xattr-shim.h xattr.h
	if ! use static-libs; then
		find "${ED}" -name '*.la' -delete || die
	fi
}