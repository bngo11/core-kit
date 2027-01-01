# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit linux-info

MY_P="wireless-regdb-${PV:0:4}.${PV:4:2}.${PV:6:2}"

DESCRIPTION="Wireless Regulatory database for Linux"
HOMEPAGE="https://wireless.docs.kernel.org/en/latest/en/developers/regulatory/wireless-regdb.html"
SRC_URI="https://mirrors.edge.kernel.org/pub/software/network/wireless-regdb/wireless-regdb-2026.12.31.tar.xz -> wireless-regdb-2026.12.31.tar.xz"
S="${WORKDIR}/${MY_P}"

LICENSE="ISC"
SLOT="0"
KEYWORDS="*"

src_compile() {
	einfo "Installing upstream-signed binary regulatory database."
}

src_install() {
	insinto /lib/firmware
	doins regulatory.db regulatory.db.p7s
	echo '.so man5/regulatory.bin.5' > regulatory.db.5 || die
	doman regulatory.db.5 regulatory.bin.5
	dodoc README db.txt
}