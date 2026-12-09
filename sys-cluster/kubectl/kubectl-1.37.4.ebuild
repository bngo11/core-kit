# Distributed under the terms of the GNU General Public License v2

EAPI=7
inherit bash-completion-r1 go-module

DESCRIPTION="CLI to run commands against Kubernetes clusters"
HOMEPAGE="https://kubernetes.io"
SRC_URI="https://github.com/kubernetes/kubernetes/tarball/a47f1247a6227255a141502a548fde1828133c6f -> kubernetes-1.37.4-a47f124.tar.gz
https://direct.funtoo.org/2b/19/24/2b1924ee9ba1267c4cd661e2095be5d6e306b60cfc66864c9dab18cc867e7d7478ce8e6b8d66bba953c793de588410ce025d2de3b49b24ed4ac6715d184fdda0 -> kubectl-1.37.4-funtoo-go-bundle-04732c66a70092b2f3d1e0a62b166fd42f922f0445ac92038f1e17102b5f6096bd95ed9b004a7357a4d762518452d31869c915936b167bfc30c46b95a549f6c0.tar.gz"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="*"
IUSE="hardened"

DEPEND="!sys-cluster/kubernetes"
BDEPEND=">=dev-lang/go-1.21"

RESTRICT+=" test"

src_unpack() {
	default
	rm -rf ${S}
	mv ${WORKDIR}/kubernetes-kubernetes-* ${S} || die
}

src_compile() {
	CGO_LDFLAGS="$(usex hardened '-fno-PIC ' '')" \
	FORCE_HOST_GO=yes \
		emake -j1 GOFLAGS="" GOLDFLAGS="" LDFLAGS="" WHAT=cmd/${PN}
}

src_install() {
	dobin _output/bin/${PN}
	_output/bin/${PN} completion bash > ${PN}.bash || die
	_output/bin/${PN} completion zsh > ${PN}.zsh || die
	newbashcomp ${PN}.bash ${PN}
	insinto /usr/share/zsh/site-functions
	newins ${PN}.zsh _${PN}
}