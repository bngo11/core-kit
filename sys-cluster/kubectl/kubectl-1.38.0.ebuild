# Distributed under the terms of the GNU General Public License v2

EAPI=7
inherit bash-completion-r1 go-module

DESCRIPTION="CLI to run commands against Kubernetes clusters"
HOMEPAGE="https://kubernetes.io"
SRC_URI="https://github.com/kubernetes/kubernetes/tarball/a4bf41f1d6d8b4d6df46efffe53d7b7de1ba22b1 -> kubernetes-1.38.0-a4bf41f.tar.gz
https://direct.funtoo.org/9a/b7/5e/9ab75e55da56fee6bfb080e390d43cfafdc755a53aaba32c746990d73c50943b084f76811250a76c5d29d390cb289b5e449df0f6ec3cf84b0a20d757ba001fe3 -> kubectl-1.38.0-funtoo-go-bundle-b58e0748a9f99c69f79fc4a6af6c5b0a349065679a0e23ea7488c6a0b78554444379be784d9935f1aa2eca4c0ed65b95b3a631301408e460225cd29adb8d2237.tar.gz"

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