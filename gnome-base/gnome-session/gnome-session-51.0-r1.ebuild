# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit gnome3 meson

DESCRIPTION="Gnome session manager"
HOMEPAGE="https://gitlab.gnome.org/GNOME/gnome-session"
SRC_URI=" https://download.gnome.org/sources/gnome-session/51/gnome-session-51.0.tar.xz -> gnome-session-51.0.tar.xz "

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="*"


IUSE="dinit doc +openrc wayland"
REQUIRED_USE="|| ( dinit openrc )"

DEPEND="
	>=dev-libs/glib-2.74.0:2=[dbus]
	x11-libs/gdk-pixbuf:2
	>=x11-libs/gtk+-3.24.34:3
	>=dev-libs/json-glib-1.6.6
	>=gnome-base/gnome-desktop-43:4
	wayland? ( media-libs/mesa[gles2] )
	!wayland? ( media-libs/mesa[gles2,X(+)] )

	media-libs/libepoxy
	x11-libs/libSM
	x11-libs/libICE
	x11-libs/libX11
	x11-libs/libXcomposite

	sys-auth/elogind
"

# x11-misc/xdg-user-dirs{,-gtk} are needed to create the various XDG_*_DIRs, and
# create .config/user-dirs.dirs which is read by glib to get G_USER_DIRECTORY_*
# xdg-user-dirs-update is run during login (see 10-user-dirs-update-gnome below).
# sys-apps/dbus[X] is needed for session management.
RDEPEND="${DEPEND}
	>=gnome-base/gsettings-desktop-schemas-43.0
	x11-themes/adwaita-icon-theme
	sys-apps/dbus[X]
	x11-misc/xdg-user-dirs
	x11-misc/xdg-user-dirs-gtk
	dinit? ( >=gnome-base/gnome-session-dinit-51 )
	openrc? ( !dinit? ( >=gnome-base/gnome-session-openrc-50 ) )
"

BDEPEND="
	dev-libs/libxslt
	dev-util/gdbus-codegen
	>=sys-devel/gettext-0.21
	x11-libs/xtrans
	virtual/pkgconfig
	doc? (
		app-text/xmlto
		app-text/docbook-xml-dtd:4.5 )
"

PATCHES=(
	"${FILESDIR}"/${PN}-50.0-make-systemd-optional.patch
	#"${FILESDIR}"/${PN}-49.0-openrc.patch
	#"${FILESDIR}"/${PN}-47.0-support-elogind.patch
	#"${FILESDIR}"/${PN}-46.0-whitelist-xdg-session-id.patch
	#"${FILESDIR}"/51eeea93291bf5f36ac99e528a22401cd17e0e23.patch
	#"${FILESDIR}"/no-bash.patch
	#"${FILESDIR}"/no-gsd-wacom.patch
	#"${FILESDIR}"/no-x11-session.patch
)

src_prepare() {
	gnome3_src_prepare
}

src_configure() {
	local emesonargs=(
		-Dsystemd=false
		$(meson_use doc docbook)
		$(meson_use doc man)
	)

	meson_src_configure
}

src_install() {
	meson_src_install

	dodir /etc/X11/Sessions
	exeinto /etc/X11/Sessions
	doexe "${FILESDIR}/Gnome"

	insinto /usr/share/applications
	newins "${FILESDIR}/defaults.list-r4" gnome-mimeapps.list

	dodir /etc/X11/xinit/xinitrc.d/
	exeinto /etc/X11/xinit/xinitrc.d/
	newexe "${FILESDIR}/15-xdg-data-gnome-r1" 15-xdg-data-gnome

	# This should be done here as discussed in bug #270852
	newexe "${FILESDIR}/10-user-dirs-update-gnome-r1" 10-user-dirs-update-gnome

	# Set XCURSOR_THEME from current dconf setting instead of installing
	# default cursor symlink globally and affecting other DEs (bug #543488)
	# https://bugzilla.gnome.org/show_bug.cgi?id=711703
	newexe "${FILESDIR}/90-xcursor-theme-gnome" 90-xcursor-theme-gnome
}

pkg_postinst() {
	gnome3_pkg_postinst

	if ! has_version gnome-base/gdm && ! has_version x11-misc/sddm; then
		ewarn "If you use a custom .xinitrc for your X session,"
		ewarn "make sure that the commands in the xinitrc.d scripts are run."
	fi
}

pkg_postrm() {
	gnome3_pkg_postinst
}