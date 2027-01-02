# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit dinit toolchain-funcs

DESCRIPTION="GNOME 50/51 session leader and user dinit units"
HOMEPAGE="https://www.funtoo.org/"
SRC_URI=""
S="${WORKDIR}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="*"

COMMON_DEPEND="
	>=dev-libs/glib-2.82.0:2
	>=sys-auth/elogind-242
"
RDEPEND="${COMMON_DEPEND}
	sys-apps/dbus
	sys-apps/dinit
	sys-apps/turnstile
	>=gnome-base/gnome-session-50
	!gnome-base/gnome-session-openrc
"
DEPEND="${COMMON_DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	local cc="$(tc-getCC)"
	local pkg_cflags pkg_libs
	pkg_cflags="$($(tc-getPKG_CONFIG) --cflags glib-2.0 gio-2.0 gio-unix-2.0 libelogind)" || die
	pkg_libs="$($(tc-getPKG_CONFIG) --libs glib-2.0 gio-2.0 gio-unix-2.0 libelogind)" || die

	einfo "Building gnome-session-init-worker (dinit leader)"
	${cc} ${CFLAGS} ${CPPFLAGS} -Wall -Wextra \
		"${FILESDIR}"/leader-dinit.c \
		${pkg_cflags} ${LDFLAGS} ${pkg_libs} \
		-o "${T}"/gnome-session-init-worker || die "Failed to build gnome-session-init-worker"

	einfo "Building gnome-session-ctl (dinit controller)"
	${cc} ${CFLAGS} ${CPPFLAGS} -Wall -Wextra \
		"${FILESDIR}"/gnome-session-ctl.c \
		${pkg_cflags} ${LDFLAGS} ${pkg_libs} \
		-o "${T}"/gnome-session-ctl || die "Failed to build gnome-session-ctl"
}

src_install() {
	exeinto /usr/libexec
	doexe "${T}"/gnome-session-init-worker
	doexe "${T}"/gnome-session-ctl
	doexe "${FILESDIR}"/gnome-session-service-wrapper

	dinit_doscript "${FILESDIR}"/gnome-shell-wrapper

	dinit_douser \
		"${FILESDIR}"/gnome-session@ \
		"${FILESDIR}"/gnome-session-dbus@ \
		"${FILESDIR}"/gnome-shell@ \
		"${FILESDIR}"/gnome-session-init@ \
		"${FILESDIR}"/gnome-session-monitor \
		"${FILESDIR}"/gnome-settings-daemon \
		"${FILESDIR}"/gsd@
}
