#!/usr/bin/env python3


async def generate(hub, **pkginfo):
	json_data = await hub.pkgtools.fetch.get_page(
		"https://api.github.com/repos/thom311/libnl/releases",
		is_json=True,
	)
	version = None
	url = None
	asset_name = None

	for item in json_data:
		try:
			if item["prerelease"] or item["draft"]:
				continue

			version = item["name"].split(" ")[-1]
			list(map(int, version.split(".")))

			for asset in item["assets"]:
				name = asset["name"]
				if name.endswith("tar.gz") and "doc" not in name:
					asset_name = name
					url = asset["browser_download_url"]
					break

			if url:
				break

		except (KeyError, IndexError, ValueError):
			continue

	if version and url:
		ebuild = hub.pkgtools.ebuild.BreezyBuild(
			**pkginfo,
			version=version,
			artifacts=[hub.pkgtools.ebuild.Artifact(url=url, final_name=asset_name)],
		)
		ebuild.push()

# vim: ts=4 sw=4 noet
