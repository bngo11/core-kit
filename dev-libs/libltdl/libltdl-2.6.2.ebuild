# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic

MY_P="libtool-${PV}"

DESCRIPTION="A shared library tool for developers (libltdl runtime library)"
HOMEPAGE="https://www.gnu.org/software/libtool/"
SRC_URI="https://ftp.gnu.org/gnu/libtool/libtool-2.6.2.tar.xz -> libtool-2.6.2.tar.xz"
S="${WORKDIR}/${MY_P}/libltdl"

LICENSE="LGPL-2+"
SLOT="0"
KEYWORDS="*"
IUSE="static-libs"
RESTRICT="test"

BDEPEND="app-arch/xz-utils"

src_configure() {
	filter-lto
	append-lfs-flags
	econf 		--enable-ltdl-install 		$(use_enable static-libs static)
}