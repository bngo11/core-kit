# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit dinit linux-info meson pam udev xdg-utils

DESCRIPTION="The systemd project's logind, extracted to a standalone package"
HOMEPAGE="https://github.com/elogind/elogind"
SRC_URI="https://github.com/elogind/${PN}/archive/v${PV}.tar.gz"

LICENSE="CC0-1.0 LGPL-2.1+ public-domain"
SLOT="0"
KEYWORDS="*"
IUSE="+acl debug dinit doc +openrc +pam +policykit selinux"

BDEPEND="
	app-text/docbook-xml-dtd:4.5
	app-text/docbook-xsl-stylesheets
	dev-util/gperf
	dev-util/intltool
	virtual/pkgconfig
"
DEPEND="
	sys-apps/util-linux
	sys-libs/libcap
	virtual/libudev:=
	acl? ( sys-apps/acl )
	pam? ( sys-libs/pam )
	selinux? ( sys-libs/libselinux )
"
RDEPEND="${DEPEND}
	!sys-apps/systemd
	dinit? ( sys-apps/turnstile )
"
PDEPEND="
	sys-apps/dbus
	policykit? ( sys-auth/polkit )
"

DOCS=( README.md )

PATCHES=(
	"${FILESDIR}/elogind-257.16-xml.patch"
)

pkg_setup() {
	local CONFIG_CHECK="~CGROUPS ~EPOLL ~INOTIFY_USER ~SIGNALFD ~TIMERFD"

	use kernel_linux && linux-info_pkg_setup
}

src_prepare() {
	if use dinit; then
		PATCHES+=(
			"${FILESDIR}/elogind-257.16-no-runtime-dir.patch"
			"${FILESDIR}/elogind-257.16-linger-path.patch"
			"${FILESDIR}/elogind-257.16-turnstile-dbus-session.patch"
			"${FILESDIR}/elogind-257.16-dbus-activation.patch"
		)
	fi

	default
	xdg_environment_reset
}

src_configure() {
	local cgroupmode="unified"
	local cgroupctrl="elogind"

	if ! use dinit; then
		cgroupctrl="openrc"
		cgroupmode="legacy"
		if [[ -r "${EPREFIX}/etc/rc.conf" ]]; then
			local rccgroupmode="$(grep rc_cgroup_mode "${EPREFIX}/etc/rc.conf" | cut -d '"' -f 2)"
			if [[ "xhybrid" = "x${rccgroupmode}" ]]; then
				cgroupmode="hybrid"
			elif [[ "xunified" = "x${rccgroupmode}" ]]; then
				cgroupmode="unified"
			fi
		fi
	fi

	local emesonargs=(
		-Ddocdir="${EPREFIX}/usr/share/doc/${PF}"
		-Dhtmldir="${EPREFIX}/usr/share/doc/${PF}/html"
		-Dpamlibdir="$(getpam_mod_dir)"
		-Dudevrulesdir="${EPREFIX}$(get_udevdir)"/rules.d
		--libdir="${EPREFIX}"/usr/$(get_libdir)
		-Dbashcompletiondir="${EPREFIX}/usr/share/bash-completion/completions"
		-Dman=auto
		-Dsmack=true
		-Dcgroup-controller="${cgroupctrl}"
		-Ddefault-hierarchy="${cgroupmode}"
		-Ddefault-kill-user-processes=false
		--buildtype "$(usex debug debug release)"
		$(meson_feature acl)
		$(meson_feature doc html)
		$(meson_feature pam)
		$(meson_feature selinux)
		-Dutmp="$(usex elibc_musl false true)"
	)

	meson_src_configure
}

src_install() {
	meson_src_install

	# OpenRC init/conf scripts
	newinitd "${FILESDIR}"/${PN}.init ${PN}
	sed -e "s#@libdir@#usr/libexec#" "${FILESDIR}"/${PN}.conf.in > ${PN}.conf || die
	newconfd ${PN}.conf ${PN}

	# Chimera-style dinit service + tmpfiles
	dinit_newservice "${FILESDIR}"/elogind.dinit elogind
	dinit_enable elogind

	insinto /usr/lib/tmpfiles.d
	newins "${FILESDIR}"/elogind.tmpfiles elogind.conf
}

pkg_postinst() {
	if ! use pam; then
		ewarn "${PN} will not be managing user logins/seats without USE=\"pam\"!"
		ewarn "In other words, it will be useless for most applications."
		ewarn
	fi
	if ! use policykit; then
		ewarn "loginctl will not be able to perform privileged operations without"
		ewarn "USE=\"policykit\"! That means e.g. no suspend or hibernate."
		ewarn
	fi
	if use dinit; then
		elog "elogind was built with USE=dinit (Chimera-style):"
		elog "  - XDG_RUNTIME_DIR and user lingering are delegated to sys-apps/turnstile"
		elog "  - /usr/lib/dinit.d/elogind is enabled by default via boot.d"
	elif use openrc && command -v rc-config >/dev/null 2>&1; then
		if [[ "$(rc-config list boot | grep elogind)" != "" ]]; then
			elog "elogind is currently started from boot runlevel."
		elif [[ "$(rc-config list default | grep elogind)" != "" ]]; then
			ewarn "elogind is currently started from default runlevel."
			ewarn "Please remove elogind from the default runlevel and"
			ewarn "add it to the boot runlevel by:"
			ewarn "# rc-update del elogind default"
			ewarn "# rc-update add elogind boot"
		else
			elog "elogind is currently not started from any runlevel."
			elog "You may add it to the boot runlevel by:"
			elog "# rc-update add elogind boot"
		fi
	fi
}
