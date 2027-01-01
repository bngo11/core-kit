#!/usr/bin/env python3
import re
from packaging import version


async def generate(hub, **pkginfo):
	tags = await hub.pkgtools.fetch.get_page(
		"https://gitlab.com/api/v4/projects/psmisc%2Fpsmisc/repository/tags?per_page=20",
		is_json=True,
	)
	stable = []
	for t in tags:
		m = re.fullmatch(r"v(\d+(?:\.\d+)+)", t.get("name", ""))
		if m:
			stable.append(m.group(1))
	if not stable:
		raise hub.pkgtools.ebuild.BreezyError("No stable psmisc tags found")
	latest = max(stable, key=version.parse)
	url = f"https://downloads.sourceforge.net/psmisc/psmisc-{latest}.tar.xz"
	ebuild = hub.pkgtools.ebuild.BreezyBuild(
		**pkginfo,
		version=latest,
		artifacts=[hub.pkgtools.ebuild.Artifact(url=url)],
	)
	ebuild.push()
