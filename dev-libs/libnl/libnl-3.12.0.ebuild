# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_OPTIONAL=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3+ )

inherit distutils-r1 libtool

LIBNL_P=${P/_/-}

DESCRIPTION="Libraries providing APIs to netlink protocol based Linux kernel interfaces"
HOMEPAGE="https://www.infradead.org/~tgr/libnl/ https://github.com/thom311/libnl"
SRC_URI="
	https://github.com/thom311/libnl/releases/download/libnl3_12_0/libnl-3.12.0.tar.gz -> libnl-3.12.0.tar.gz
"

LICENSE="LGPL-2.1 utils? ( GPL-2 )"
SLOT="3"
KEYWORDS="*"
IUSE="+debug python static-libs +threads utils"

RDEPEND="
	python? ( ${PYTHON_DEPS} )
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	sys-devel/bison
	sys-devel/flex
	virtual/pkgconfig
	python? (
		${PYTHON_DEPS}
		${DISTUTILS_DEPS}
		dev-lang/swig
	)
"
REQUIRED_USE="
	python? ( ${PYTHON_REQUIRED_USE} )
"

DOCS=( ChangeLog )

S="${WORKDIR}/${LIBNL_P}"

src_prepare() {
	default
	elibtoolize

	if use python; then
		# SWIG 4.5.0+ removed Python 2 C-API compatibility macros (PyInt_*, PyString_*).
		sed -i \
			-e 's/PyInt_Check/PyLong_Check/g' \
			-e 's/PyInt_AsLong/PyLong_AsLong/g' \
			-e 's/PyInt_FromLong/PyLong_FromLong/g' \
			-e 's/PyString_Check/PyBytes_Check/g' \
			-e 's/PyString_AsString/PyBytes_AsString/g' \
			python/netlink/capi.i python/netlink/genl/capi.i || die

		# Use setuptools directly and ensure build_ext generates SWIG capi.py
		# modules before build_py packages them into the wheel.
		sed -i \
			-e 's/from distutils.core import setup, Extension/from setuptools import setup, Extension\nfrom setuptools.command.build_py import build_py as _build_py\n\nclass build_py(_build_py):\n    def run(self):\n        self.run_command("build_ext")\n        super().run()/' \
			-e 's/ext_modules=\[netlink_capi, route_capi, genl_capi\],/ext_modules=[netlink_capi, route_capi, genl_capi],\n    cmdclass={"build_py": build_py},/' \
			python/setup.py.in || die

		pushd "${S}"/python >/dev/null || die
		distutils-r1_src_prepare
		popd >/dev/null || die
	fi
}

src_configure() {
	export YACC=yacc.bison
	econf \
		$(use_enable utils cli) \
		$(use_enable debug) \
		$(use_enable static-libs static) \
		$(use_enable threads pthreads) \
		--disable-silent-rules
}

src_compile() {
	default

	if use python; then
		pushd python >/dev/null || die
		distutils-r1_src_compile
		popd >/dev/null || die
	fi
}

src_install() {
	default

	if use python; then
		# Unset DOCS= since distutils-r1.eclass interferes
		local DOCS=()
		pushd python >/dev/null || die
		distutils-r1_src_install
		popd >/dev/null || die
	fi

	find "${ED}" -name '*.la' -delete || die
}