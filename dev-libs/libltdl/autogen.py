#!/usr/bin/env python3
import re
from packaging import version


async def generate(hub, **pkginfo):
	base_url = "https://ftp.gnu.org/gnu/libtool/"
	html = await hub.pkgtools.fetch.get_page(base_url)
	matches = set(re.findall(r'libtool-(\d+(?:\.\d+)+)\.tar\.xz', html))
	if not matches:
		raise hub.pkgtools.ebuild.BreezyError("No libtool tarballs found for libltdl")
	latest = max(matches, key=version.parse)
	url = f"{base_url}libtool-{latest}.tar.xz"
	ebuild = hub.pkgtools.ebuild.BreezyBuild(
		**pkginfo,
		version=latest,
		artifacts=[hub.pkgtools.ebuild.Artifact(url=url)],
	)
	ebuild.push()
