# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit udev user

MY_P="fuse-${PV}"

DESCRIPTION="Common files for multiple slots of sys-fs/fuse"
HOMEPAGE="https://github.com/libfuse/libfuse"
SRC_URI="https://github.com/libfuse/libfuse/releases/download/fuse-3.18.3/fuse-3.18.3.tar.gz -> fuse-3.18.3.tar.gz"
S="${WORKDIR}/${MY_P}"

LICENSE="GPL-2 LGPL-2.1"
SLOT="0"
KEYWORDS="*"

BDEPEND="virtual/pkgconfig"
RDEPEND="!<sys-fs/fuse-2.9.7-r1:0"

pkg_setup() {
	enewgroup cuse
}

src_compile() { :; }

src_install() {
	udev_newrules - 99-cuse.rules <<-EOF
		KERNEL=="cuse", GROUP="cuse", OPTIONS+="static_node=cuse"
	EOF
	newinitd "${FILESDIR}"/fuse.init fuse
	insinto /etc
	doins util/fuse.conf
}

pkg_postinst() {
	udev_reload
}

pkg_postrm() {
	udev_reload
}