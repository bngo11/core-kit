# Distributed under the terms of the GNU General Public License v2

EAPI=8

LIBTOOLIZE="true"
WANT_LIBTOOL="none"
inherit autotools flag-o-matic multiprocessing prefix

DESCRIPTION="A shared library tool for developers"
HOMEPAGE="https://www.gnu.org/software/libtool/"
SRC_URI="https://ftp.gnu.org/gnu/libtool/libtool-2.6.2.tar.xz -> libtool-2.6.2.tar.xz
"

LICENSE="GPL-2+"
SLOT="2"
KEYWORDS="*"
IUSE="vanilla"

RDEPEND="
	sys-devel/gnuconfig
	>=sys-devel/autoconf-2.69:*
	>=sys-devel/automake-1.13:*
"
DEPEND="${RDEPEND}"

PATCHES=(
	"${FILESDIR}"/${PN}-2.4.6-ppc64le.patch
	"${FILESDIR}"/${PN}-2.2.6a-darwin-module-bundle.patch
	"${FILESDIR}"/${PN}-2.4.6-darwin-use-linux-version.patch
	"${FILESDIR}"/${PN}-2.4.6-pthread_bootstrapped.patch
)

src_prepare() {
	chmod +w build-aux/ltmain.sh || die
	if use vanilla; then
		eapply_user
		return 0
	else
		default
	fi

	if use prefix; then
		eapply "${FILESDIR}"/${PN}-2.2.10-eprefix.patch
		eprefixify m4/libtool.m4
	fi

	pushd libltdl >/dev/null || die
	AT_NOELIBTOOLIZE=yes eautoreconf
	popd >/dev/null || die
	AT_NOELIBTOOLIZE=yes eautoreconf

	touch doc/*.1 || die
	export HELP2MAN=true
}

src_configure() {
	export CONFIG_SHELL="${EPREFIX}"/bin/bash
	export ac_cv_path_SED="sed"
	export ac_cv_path_EGREP="grep -E"
	export ac_cv_path_EGREP_TRADITIONAL="grep -E"
	export ac_cv_path_FGREP="grep -F"
	export ac_cv_path_GREP="grep"
	export ac_cv_path_lt_DD="dd"

	local myeconfargs=(
		--disable-ltdl-install
		--enable-static
	)
	[[ ${CHOST} == *-darwin* ]] && myeconfargs+=( "--program-prefix=g" )
	ECONF_SOURCE="${S}" econf "${myeconfargs[@]}"
}

src_install() {
	default
	local x
	while read -d $'\0' -r x; do
		ln -sf "${EPREFIX}"/usr/share/gnuconfig/${x##*/} "${x}" || die
	done < <(find "${ED}" '(' -name config.guess -o -name config.sub ')' -print0)
}