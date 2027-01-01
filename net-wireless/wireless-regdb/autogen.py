#!/usr/bin/env python3
import re
from packaging import version


async def generate(hub, **pkginfo):
	base_url = "https://mirrors.edge.kernel.org/pub/software/network/wireless-regdb/"
	html = await hub.pkgtools.fetch.get_page(base_url)
	matches = set(re.findall(r'wireless-regdb-(\d{4}\.\d{2}\.\d{2})\.tar\.xz', html))
	if not matches:
		raise hub.pkgtools.ebuild.BreezyError("No wireless-regdb tarballs found")
	latest_dotted = max(matches, key=version.parse)
	portage_ver = latest_dotted.replace(".", "")
	url = f"{base_url}wireless-regdb-{latest_dotted}.tar.xz"
	ebuild = hub.pkgtools.ebuild.BreezyBuild(
		**pkginfo,
		version=portage_ver,
		artifacts=[hub.pkgtools.ebuild.Artifact(url=url)],
	)
	ebuild.push()
