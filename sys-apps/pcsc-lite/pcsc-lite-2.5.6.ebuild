# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3+ )

inherit meson python-single-r1 udev user

DESCRIPTION="PC/SC Architecture smartcard middleware library"
HOMEPAGE="https://pcsclite.apdu.fr https://github.com/LudovicRousseau/PCSC"
SRC_URI="https://pcsclite.apdu.fr/files/pcsc-lite-2.5.6.tar.xz -> pcsc-lite-2.5.6.tar.xz
"

LICENSE="BSD GPL-3+ BSD-2 ISC GPL-2"
SLOT="0"
KEYWORDS="*"
IUSE="embedded libusb policykit selinux +udev"
REQUIRED_USE="^^ ( udev libusb ) ${PYTHON_REQUIRED_USE}"

DEPEND="
	libusb? ( virtual/libusb:1 )
	udev? ( virtual/libudev:= )
	policykit? ( >=sys-auth/polkit-0.111 )
	${PYTHON_DEPS}
"
RDEPEND="${DEPEND}
	selinux? ( sec-policy/selinux-pcscd )
"
BDEPEND="
	sys-devel/flex
	virtual/pkgconfig
"

pkg_setup() {
	python-single-r1_pkg_setup
	enewgroup openct
	enewgroup pcscd
	enewuser pcscd -1 -1 /run/pcscd pcscd
}

src_configure() {
	local emesonargs=(
		-Dusbdropdir="${EPREFIX}"/usr/$(get_libdir)/readers/usb
		-Dipcdir=/run/pcscd
		-Dlibsystemd=false
		$(meson_use embedded)
		$(meson_use udev libudev)
		$(meson_use libusb)
		$(meson_use policykit polkit)
	)
	meson_src_configure
}

src_install() {
	meson_src_install
	dodoc HELP SECURITY
	newinitd "${FILESDIR}"/pcscd-init.7 pcscd
	if use udev; then
		insinto "$(get_udevdir)"/rules.d
		doins "${FILESDIR}"/99-pcscd-hotplug.rules
	fi
	[[ -f "${ED}"/usr/bin/pcsc-spy ]] && python_fix_shebang "${ED}"/usr/bin/pcsc-spy
}