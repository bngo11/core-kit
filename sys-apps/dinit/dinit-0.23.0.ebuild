# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit bash-completion-r1 dinit toolchain-funcs

DESCRIPTION="Service manager and init system with dependency tracking"
HOMEPAGE="https://davmac.org/projects/dinit"
SRC_URI="https://github.com/davmac314/${PN}/archive/v${PV}.tar.gz -> ${P}.tar.gz"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="*"
IUSE="caps +cgroups +initgroups +ioprio +oom-adj sysv-utils utmpx"

DEPEND="
	caps? ( sys-libs/libcap )
"
RDEPEND="${DEPEND}
	sysv-utils? (
		!sys-apps/sysvinit
		!sys-apps/openrc[sysv-utils]
	)
"

src_configure() {
	tc-export CXX

	local myconf=(
		--platform=Linux
		--prefix="${EPREFIX}/usr"
		--bindir="${EPREFIX}/usr/bin"
		--sbindir="${EPREFIX}/sbin"
		--mandir="${EPREFIX}/usr/share/man"
		--syscontrolsocket=/run/dinitctl
		--default-auto-restart=on-failure
		--disable-strip
		--enable-shutdown
		--shutdown-prefix="$(usex sysv-utils '' 'dinit-')"
		--$(usex caps enable disable)-capabilities
		--$(usex cgroups enable disable)-cgroups
		--$(usex initgroups enable disable)-initgroups
		--$(usex ioprio enable disable)-ioprio
		--$(usex oom-adj enable disable)-oom-adj
		--$(usex utmpx enable disable)-utmpx
	)

	echo "./configure ${myconf[*]}"
	./configure "${myconf[@]}" || die "configure failed"
}

src_compile() {
	emake CXX="$(tc-getCXX)" CXXFLAGS="${CXXFLAGS}" LDFLAGS="${LDFLAGS}"
}

src_test() {
	emake check
}

src_install() {
	emake DESTDIR="${D}" install

	dobashcomp contrib/shell-completion/bash/dinitctl

	insinto /usr/share/zsh/site-functions
	doins contrib/shell-completion/zsh/_dinit

	insinto /usr/share/fish/vendor_completions.d
	doins contrib/shell-completion/fish/dinitctl.fish

	keepdir \
		/etc/dinit.d/boot.d \
		/etc/dinit.d/user/boot.d \
		"$(dinit_get_bootdir)" \
		"$(dinit_get_user_bootdir)"

	einstalldocs
}

pkg_postinst() {
	if ! use sysv-utils; then
		elog "dinit was installed without USE=sysv-utils so it can coexist with"
		elog "OpenRC/sysvinit. Shutdown utilities are prefixed with 'dinit-'."
		elog "To test booting with dinit, add init=/usr/sbin/dinit-init to your"
		elog "kernel command line (requires sys-apps/dinit-chimera)."
	fi
}
