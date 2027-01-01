# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit bash-completion-r1 toolchain-funcs

DESCRIPTION="Improved Whois Client"
HOMEPAGE="https://github.com/rfc1036/whois"
SRC_URI="https://github.com/rfc1036/whois/tarball/1024386831c8ee4e0ae24026fa932771bf369fe9 -> whois-5.6.6-1024386.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="*"
IUSE="iconv idn nls"

RDEPEND="
	iconv? ( virtual/libiconv )
	idn? ( net-dns/libidn2:= )
	nls? ( virtual/libintl )
"
DEPEND="${RDEPEND}"
BDEPEND="
	>=dev-lang/perl-5
	virtual/pkgconfig
	nls? ( sys-devel/gettext )
"

PATCHES=(
	"${FILESDIR}"/whois-5.3.0-libidn_automagic.patch
)

post_src_unpack() {
	if [ ! -d "${S}" ]; then
		mv "${WORKDIR}"/rfc1036-* "${S}" || die
	fi
}

src_prepare() {
	default
	if ! use nls; then
		sed -i -e '/ENABLE_NLS/s:define:undef:' config.h || die
	fi
}

src_configure() { :; }

src_compile() {
	tc-export CC PKG_CONFIG
	local myemakeargs=(
		prefix="${EPREFIX}/usr"
		CONFIG_FILE="${EPREFIX}/etc/whois.conf"
		$(usev iconv HAVE_ICONV=1)
		$(usev idn HAVE_LIBIDN=1)
		$(usev nls LOCALEDIR=1)
		whois
		mkpasswd
		$(usev nls pos)
	)
	emake "${myemakeargs[@]}"
}

src_install() {
	local myemakeargs=(
		prefix="${EPREFIX}/usr"
		DESTDIR="${D}"
		BASHCOMPDIR="$(get_bashcompdir)"
		install-whois
		install-mkpasswd
		install-bashcomp
		$(usev nls install-pos)
	)
	emake "${myemakeargs[@]}"
	insinto /etc
	doins whois.conf
	dodoc README debian/changelog
}