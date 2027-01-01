# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="A perfect hash function generator"
HOMEPAGE="https://www.gnu.org/software/gperf/"
SRC_URI="https://ftp.gnu.org/gnu/gperf/gperf-3.3.tar.gz -> gperf-3.3.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="*"

src_prepare() {
	default
	sed -i -e "/^CPPFLAGS /s:=:+=:" */Makefile.in || die
}

src_configure() {
	econf --cache-file="${S}"/config.cache
}