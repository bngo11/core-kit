# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit dinit gnome3 pam readme.gentoo-r1 udev user meson

DESCRIPTION="GNOME Display Manager for managing graphical display servers and user logins"
HOMEPAGE="https://wiki.gnome.org/Projects/GDM"
SRC_URI="https://download.gnome.org/sources/gdm/51/gdm-51.2.tar.xz -> gdm-51.2.tar.xz"

LICENSE="
	GPL-2+
"
SLOT="0"
IUSE="accessibility audit bluetooth-sound dinit fprint +introspection +openrc +plymouth selinux smartcard test"
RESTRICT="!test? ( test )"
KEYWORDS="*"


COMMON_DEPEND="
	virtual/udev
	>=dev-libs/glib-2.74.0:2=
	>=dev-libs/libgudev-237:=
	>=x11-libs/gtk+-3.24.34:3
	>=gnome-base/dconf-0.40
	>=gnome-base/gnome-settings-daemon-43.0
	gnome-base/gsettings-desktop-schemas
	>=media-libs/libcanberra-0.30[gtk3]
	sys-apps/dbus
	>=sys-apps/accountsservice-22.08.8

	x11-base/xorg-server
	x11-libs/libXau
	x11-libs/libX11
	x11-libs/libXdmcp
	x11-libs/libxcb
	>=x11-misc/xdg-utils-1.1.3

	sys-libs/pam
	sys-apps/keyutils:=
	>=sys-auth/elogind-241.3[pam]

	sys-auth/pambase

	audit? ( sys-process/audit )
	introspection? ( >=dev-libs/gobject-introspection-1.74.0:= )
	plymouth? ( sys-boot/plymouth )
	selinux? ( sys-libs/libselinux )
	>=sys-apps/tcp-wrappers-7.6
"
# XXX: These deps are from session and desktop files in data/ directory
# fprintd is used via dbus by gdm-fingerprint-extension
RDEPEND="${COMMON_DEPEND}
	>=gnome-base/gnome-session-43.0
	>=gnome-base/gnome-shell-43.0
	x11-apps/xhost

	accessibility? (
		>=app-accessibility/orca-43.0
		gnome-extra/mousetweaks )
	fprint? (
		sys-auth/fprintd
		sys-auth/pam_fprint )
	dinit? ( sys-apps/turnstile )
	gnome-base/adrien-gdm-keyboard"

# FL-7755: for adrien-gdm-keyboard

DEPEND="${COMMON_DEPEND}
	x11-base/xorg-proto
"
BDEPEND="
	app-text/docbook-xml-dtd:4.5
	dev-util/gdbus-codegen
	>=dev-util/intltool-0.51.0
	dev-util/itstool
	>=sys-devel/gettext-0.21
	virtual/pkgconfig
	test? ( >=dev-libs/check-0.12.0 )
	app-text/yelp-tools
"

DOC_CONTENTS="
	To make GDM start at boot with OpenRC, edit /etc/conf.d to have
	DISPLAYMANAGER=\"gdm\" and enable the xdm service:\n
	# rc-update add xdm
	\n
	For passwordless login to unlock your keyring, you need to install
	sys-auth/pambase with USE=gnome-keyring and set an empty password
	on your keyring. Use app-crypt/seahorse for that.\n
	\n
	You may need to install app-crypt/coolkey and sys-auth/pam_pkcs11
	for smartcard support
"

pkg_setup() {
	enewgroup gdm
	enewgroup gdm-greeter
	enewgroup video # Just in case it hasn't been created yet
	enewuser gdm -1 -1 /var/lib/gdm gdm,video
	enewuser gdm-greeter -1 /bin/bash /var/lib/gdm-greeter gdm-greeter,gdm,video

	# For compatibility with certain versions of nvidia-drivers, etc., need to
	# ensure that gdm user is in the video group
	if ! egetent group video | grep -q gdm; then
		# FIXME XXX: is this at all portable, ldap-safe, etc.?
		# XXX: egetent does not have a 1-argument form, so we can't use it to
		# get the list of gdm's groups
		local g=$(groups gdm)
		elog "Adding user gdm to video group"
		usermod -G video,${g// /,} gdm || die "Adding user gdm to video group failed"
	fi
}

PATCHES=(
	"${FILESDIR}/${PN}-42.0-logo.patch"
	"${FILESDIR}/${PN}-51.0-custom.patch"
)

src_prepare() {
	if use dinit; then
		PATCHES+=( "${FILESDIR}/${PN}-pam-dinit.patch" )
	elif use openrc; then
		PATCHES+=( "${FILESDIR}/${PN}-pam-openrc.patch" )
	fi

	gnome3_src_prepare
}

src_configure() {
	local emesonargs=(
		-Dgroup=gdm
		-Dinitial-vt=7
		-Dlogind-provider=elogind
		-Dgdm-xsession=true
		-Drun-dir=/run/gdm
		-Ddefault-pam-config=exherbo
		-Dpam-mod-dir=$(getpam_mod_dir)
		-Dat-spi-registryd-dir="${EPREFIX}"/usr/libexec
		-Dsystemd-journal=false
		-Dsystemdsystemunitdir=no
		-Dsystemduserunitdir=no
		$(meson_feature audit libaudit)
		$(meson_feature plymouth)
		$(meson_feature selinux)
	)

	meson_src_configure
}

src_install() {
	meson_src_install

	exeinto /etc/X11/xinit/xinitrc.d
	newexe "${FILESDIR}/49-keychain-r1" 49-keychain
	newexe "${FILESDIR}/50-ssh-agent-r1" 50-ssh-agent

	# gdm user's home directory
	keepdir /var/lib/gdm
	fowners gdm:gdm /var/lib/gdm

	# prevent gdm from also starting pulseaudio, and grabbing audio devices.
	insinto /var/lib/gdm/.pulse
	doins $FILESDIR/client.conf

	# install XDG_DATA_DIRS gdm changes
	echo 'XDG_DATA_DIRS="/usr/share/gdm"' > 99xdg-gdm
	doenvd 99xdg-gdm

	insinto /usr/share/pixmaps
	doins "${FILESDIR}/funtoologo.png"

	dinit_newservice "${FILESDIR}/gdm.dinit" gdm

	readme.gentoo_create_doc
}

pkg_postinst() {
	gnome3_pkg_postinst
	local d ret

	# bug #669146; gdm may crash if /var/lib/gdm subdirs are not owned by gdm:gdm
	ret=0
	ebegin "Fixing "${EROOT}"/var/lib/gdm ownership"
	chown --no-dereference gdm:gdm "${EROOT}/var/lib/gdm" || ret=1
	for d in "${EROOT}/var/lib/gdm/"{.cache,.color,.config,.dbus,.local}; do
		[[ ! -e "${d}" ]] || chown --no-dereference -R gdm:gdm "${d}" || ret=1
	done
	eend ${ret}

	readme.gentoo_print_elog
}