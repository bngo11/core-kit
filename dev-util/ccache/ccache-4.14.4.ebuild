# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake flag-o-matic prefix toolchain-funcs

DESCRIPTION="Fast compiler cache"
HOMEPAGE="https://ccache.dev/"
SRC_URI="https://github.com/ccache/ccache/releases/download/v4.14.4/ccache-4.14.4.tar.xz -> ccache-4.14.4.tar.xz"

LICENSE="GPL-3+ || ( CC0-1.0 Apache-2.0 )"
SLOT="0"
KEYWORDS="*"
IUSE="+static-c++ test"
RESTRICT="!test? ( test )"

DEPEND="
	>=app-arch/zstd-1.3.4:=
	!static-c++? ( >=dev-libs/libfmt-8.0.0:= )
	>=dev-libs/blake3-1.8.2:=
	>=dev-libs/xxhash-0.8.3
"
RDEPEND="${DEPEND}
	dev-util/shadowman
	sys-apps/gentoo-functions
"
BDEPEND="
	test? ( dev-libs/elfutils )
"

DOCS=( doc/{authors,manual,news}.adoc CONTRIBUTING.md README.md )

PATCHES=(
	"${FILESDIR}"/ccache-3.5-nvcc-test.patch
)

src_prepare() {
	cmake_src_prepare
	cp "${FILESDIR}"/ccache-config-3 ccache-config || die
	eprefixify ccache-config
}

src_configure() {
	tc-export CC OBJDUMP
	local mycmakeargs=(
		-DENABLE_DOCUMENTATION=OFF
		-DENABLE_TESTING=$(usex test)
		-DDEPS=LOCAL
		-DHTTP_STORAGE_BACKEND=OFF
		-DREDIS_STORAGE_BACKEND=OFF
	)
	if use static-c++; then
		append-ldflags -static-libstdc++
		mycmakeargs+=( -DDEP_FMT=BUNDLED )
	fi
	cmake_src_configure
}

src_install() {
	cmake_src_install
	dobin ccache-config
	insinto /usr/share/shadowman/tools
	newins - ccache <<<"${EPREFIX}/usr/lib/ccache/bin"
}

pkg_prerm() {
	if [[ -z ${REPLACED_BY_VERSION} && -z ${ROOT} ]]; then
		eselect compiler-shadow remove ccache
	fi
}

pkg_postinst() {
	if [[ -z ${ROOT} ]]; then
		eselect compiler-shadow update ccache
	fi
}