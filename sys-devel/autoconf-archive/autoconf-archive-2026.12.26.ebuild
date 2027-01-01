# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="GNU Autoconf Macro Archive"
HOMEPAGE="https://www.gnu.org/software/autoconf-archive/"
SRC_URI="https://ftp.gnu.org/gnu/autoconf-archive/autoconf-archive-2026.12.26.tar.xz -> autoconf-archive-2026.12.26.tar.xz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="*"

RDEPEND="
	!=gnome-base/gnome-common-3.14.0-r0
	!>=gnome-base/gnome-common-3.14.0-r1[-autoconf-archive(+)]
"