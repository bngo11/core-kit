# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Password hashing software that won the Password Hashing Competition (PHC)"
HOMEPAGE="https://github.com/P-H-C/phc-winner-argon2"
SRC_URI="https://github.com/P-H-C/phc-winner-argon2/tarball/62358ba2123abd17fccf2a108a301d4b52c01a7c -> phc-winner-argon2-20190702-62358ba.tar.gz"

LICENSE="|| ( Apache-2.0 CC0-1.0 )"
SLOT="0/1"
KEYWORDS="*"
IUSE="static-libs"

DOCS=( argon2-specs.pdf CHANGELOG.md README.md )

post_src_unpack() {
	if [ ! -d "${S}" ]; then
		mv "${WORKDIR}"/P-H-C-* "${S}" || die
	fi
}

src_prepare() {
	default
	if ! use static-libs; then
		sed -i -e '/LIBRARIES =/s/\$(LIB_ST)//' Makefile || die
	fi
	sed -i 		-e 's/-O3//' 		-e 's/-g//' 		-e 's/-march=\$(OPTTARGET)//' 		Makefile || die
	tc-export CC
	OPTTEST=1
	if use amd64 || use x86; then
		$(tc-getCPP) ${CFLAGS} ${CPPFLAGS} -P - <<-EOF &>/dev/null && OPTTEST=0
			#if defined(__SSE2__)
			true
			#else
			#error false
			#endif
		EOF
	fi
}

src_compile() {
	emake 		OPTTEST="${OPTTEST}" 		LIBRARY_REL="$(get_libdir)" 		PREFIX="${EPREFIX}/usr" 		ARGON2_VERSION="0~${PV}"
}

src_test() {
	emake OPTTEST="${OPTTEST}" test
}

src_install() {
	emake 		OPTTEST="${OPTTEST}" 		DESTDIR="${D}" 		LIBRARY_REL="$(get_libdir)" 		PREFIX="${EPREFIX}/usr" 		install
	einstalldocs
	doman man/argon2.1
}