# Distributed under the terms of the GNU General Public License v2

# @ECLASS: python-wheel.eclass
# @SUPPORTED_EAPIS: 7 8
# @PROVIDES: python-r1 python-single-r1
# @BLURB: Zero-build-dependency eclass for installing pre-built Python wheels (.whl).
# @DESCRIPTION:
# Installs PEP 427 Python wheels directly from ${DISTDIR} using only the
# Python standard library (zipfile, configparser, compileall), eliminating
# PEP 517 build-backend dependencies and circular bootstrap chains when
# upgrading to new Python versions.

case "${EAPI:-0}" in
	7|8)
		;;
	*)
		die "Unsupported EAPI=${EAPI:-0} for ${ECLASS}"
		;;
esac

# @ECLASS_VARIABLE: PYTHON_WHEEL_OPTIONAL
# @PRE_INHERIT
# @DEFAULT_UNSET
# @DESCRIPTION:
# If set to a non-empty value, disables automatic dependency addition and
# phase function exports.

# @ECLASS_VARIABLE: PYTHON_WHEEL_SINGLE_IMPL
# @PRE_INHERIT
# @DEFAULT_UNSET
# @DESCRIPTION:
# If set to a non-empty value, inherits python-single-r1 instead of python-r1.

# @ECLASS_VARIABLE: PYTHON_WHEEL_FILE
# @DEFAULT_UNSET
# @DESCRIPTION:
# Explicit filename of the .whl archive in ${DISTDIR}. If unset, the first
# *.whl file found in ${A} is installed.

if [[ ! ${_PYTHON_WHEEL} ]]; then

if [[ ! ${PYTHON_WHEEL_SINGLE_IMPL} ]]; then
	inherit python-r1
else
	inherit python-single-r1
fi

if [[ ! ${PYTHON_WHEEL_OPTIONAL} ]]; then
	RDEPEND="${PYTHON_DEPS}"
	BDEPEND="${PYTHON_DEPS}"
	REQUIRED_USE="${PYTHON_REQUIRED_USE}"

	EXPORT_FUNCTIONS src_unpack src_prepare src_compile src_install
fi

S="${WORKDIR}"

# @FUNCTION: _python-wheel_find_wheel
# @INTERNAL
# @DESCRIPTION:
# Echoes the full path to the wheel file in ${DISTDIR}.
_python-wheel_find_wheel() {
	if [[ -n ${PYTHON_WHEEL_FILE} ]]; then
		echo "${DISTDIR}/${PYTHON_WHEEL_FILE}"
		return
	fi

	local f
	for f in ${A}; do
		if [[ ${f} == *.whl ]]; then
			echo "${DISTDIR}/${f}"
			return
		fi
	done

	die "python-wheel: no .whl file found in A='${A}' (set PYTHON_WHEEL_FILE if needed)"
}

# @FUNCTION: _python-wheel_wrap_scripts
# @USAGE: <bindir>
# @INTERNAL
# @DESCRIPTION:
# Wraps installed Python scripts with python-exec2 (multi-impl) or moves them
# directly into <bindir> (single-impl).
_python-wheel_wrap_scripts() {
	debug-print-function ${FUNCNAME} "${@}"
	local bindir=${1}
	local scriptdir=$(python_get_scriptdir)
	local d_scriptdir=${D%/}${scriptdir}

	[[ -d ${d_scriptdir} ]] || return 0

	if [[ ${PYTHON_WHEEL_SINGLE_IMPL} ]]; then
		mkdir -p "${D%/}${bindir}" || die
		local f
		for f in "${d_scriptdir}"/*; do
			[[ -e ${f} ]] || continue
			mv "${f}" "${D%/}${bindir}/${f##*/}" || die
		done
		rmdir "${d_scriptdir}" 2>/dev/null
		return 0
	fi

	local f python_files=() non_python_files=()
	for f in "${d_scriptdir}"/*; do
		[[ -e ${f} ]] || continue
		[[ -d ${f} ]] && die "Unexpected directory in scriptdir: ${f}"

		local shebang
		read -r shebang < "${f}"
		if [[ ${shebang} == '#!'*${EPYTHON}* ]]; then
			python_files+=( "${f}" )
		else
			non_python_files+=( "${f}" )
		fi
		mkdir -p "${D%/}${bindir}" || die
	done

	local dosym=dosym
	[[ ${EAPI} == 7 ]] && dosym=dosym8

	for f in "${python_files[@]}"; do
		"${dosym}" -r /usr/lib/python-exec/python-exec2 \
			"${bindir#${EPREFIX}}/${f##*/}"
	done

	for f in "${non_python_files[@]}"; do
		mv "${f}" "${D%/}${bindir}/${f##*/}" || die
	done
}

# @FUNCTION: python-wheel_install_file
# @USAGE: <wheel-path>
# @DESCRIPTION:
# Extracts and installs <wheel-path> into ${D} for the currently active
# ${PYTHON} implementation using only Python's standard library.
python-wheel_install_file() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -eq 1 ]] || die "${FUNCNAME} takes exactly one argument: <wheel-path>"
	[[ -n ${PYTHON} ]] || die "PYTHON unset, invalid call context"

	local wheel=${1}
	local sitedir=$(python_get_sitedir)
	local scriptdir=$(python_get_scriptdir)
	local includedir=$(python_get_includedir)

	einfo "  Installing wheel ${wheel##*/} for ${EPYTHON}"
	"${PYTHON}" - "${wheel}" "${D%/}" "${sitedir}" "${scriptdir}" "${includedir}" "${EPREFIX}/usr" "${PYTHON}" <<'_EOF_' || die "Wheel installation failed for ${EPYTHON}"
import configparser
import os
import pathlib
import re
import stat
import sys
import zipfile

wheel_path, destroot, sitedir, scriptdir, includedir, prefix, interpreter = sys.argv[1:8]

def safe_join(base, rel):
    parts = pathlib.PurePosixPath(rel).parts
    if not parts or any(p in ("", ".", "..") or p.startswith("/") for p in parts):
        raise ValueError(f"Unsafe wheel member path: {rel!r}")
    return os.path.join(base, *parts)

dest_sitedir = destroot + sitedir
dest_scriptdir = destroot + scriptdir
dest_includedir = destroot + includedir
dest_prefix = destroot + prefix

os.makedirs(dest_sitedir, exist_ok=True)

dist_info_dir = None
entry_points_raw = None

with zipfile.ZipFile(wheel_path, "r") as zf:
    # Identify dist-info directory name (and distribution name for headers)
    for name in zf.namelist():
        top = name.split("/", 1)[0]
        if top.endswith(".dist-info"):
            dist_info_dir = top
            break
    dist_name = dist_info_dir[:-len(".dist-info")].split("-", 1)[0] if dist_info_dir else ""

    for info in zf.infolist():
        name = info.filename
        if name.endswith("/"):
            continue

        parts = name.split("/")
        top = parts[0]

        # Skip redundant bundled license files inside .dist-info
        if top.endswith(".dist-info") and len(parts) >= 2:
            sub = parts[1]
            if sub.startswith(("COPYING", "LICENSE")) or sub == "license_files":
                continue
            if sub == "entry_points.txt" and len(parts) == 2:
                entry_points_raw = zf.read(info).decode("utf-8")

        target = None
        is_script = False

        if top.endswith(".data") and len(parts) >= 3:
            scheme = parts[1]
            rel = "/".join(parts[2:])
            if scheme in ("purelib", "platlib"):
                target = safe_join(dest_sitedir, rel)
            elif scheme == "scripts":
                target = safe_join(dest_scriptdir, rel)
                is_script = True
            elif scheme == "headers":
                target = safe_join(os.path.join(dest_includedir, dist_name), rel)
            elif scheme == "data":
                target = safe_join(dest_prefix, rel)
            else:
                raise ValueError(f"Unsupported wheel .data scheme: {scheme!r} in {name!r}")
        else:
            target = safe_join(dest_sitedir, name)

        os.makedirs(os.path.dirname(target), exist_ok=True)
        data = zf.read(info)

        if is_script and data.startswith(b"#!python"):
            nl = data.find(b"\n")
            if nl != -1:
                data = f"#!{interpreter}".encode("utf-8") + data[nl:]
            else:
                data = f"#!{interpreter}\n".encode("utf-8")

        with open(target, "wb") as out_f:
            out_f.write(data)

        zip_mode = (info.external_attr >> 16) & 0o777
        if is_script or (zip_mode & stat.S_IXUSR):
            os.chmod(target, 0o755)
        else:
            os.chmod(target, 0o644)

# Mark Portage as the installer in .dist-info/INSTALLER
if dist_info_dir:
    installer_file = os.path.join(dest_sitedir, dist_info_dir, "INSTALLER")
    with open(installer_file, "w", encoding="utf-8") as f:
        f.write("portage\n")

# Generate console_scripts and gui_scripts wrappers from entry_points.txt
if entry_points_raw:
    cp = configparser.ConfigParser(interpolation=None)
    cp.optionxform = str
    cp.read_string(entry_points_raw)
    for section in ("console_scripts", "gui_scripts"):
        if not cp.has_section(section):
            continue
        os.makedirs(dest_scriptdir, exist_ok=True)
        for script_name, spec in cp.items(section):
            # Strip optional extras like "pkg.mod:main [extra]"
            spec_clean = re.sub(r"\s*\[.*\]\s*$", "", spec.strip())
            if ":" not in spec_clean:
                raise ValueError(f"Invalid entry point {script_name!r} = {spec!r}")
            mod_name, attr_path = spec_clean.split(":", 1)
            attr_parts = attr_path.strip().split(".")
            top_attr = attr_parts[0]
            call_expr = ".".join(attr_parts)
            script_path = safe_join(dest_scriptdir, script_name.strip())
            script_body = (
                f"#!{interpreter}\n"
                f"# -*- coding: utf-8 -*-\n"
                f"import re\n"
                f"import sys\n"
                f"from {mod_name.strip()} import {top_attr}\n"
                f"if __name__ == '__main__':\n"
                f"    sys.argv[0] = re.sub(r'(-script\\.pyw|\\.exe)?$', '', sys.argv[0])\n"
                f"    sys.exit({call_expr}())\n"
            )
            with open(script_path, "w", encoding="utf-8") as sf:
                sf.write(script_body)
            os.chmod(script_path, 0o755)
_EOF_
}

# @FUNCTION: _python-wheel_install_impl
# @INTERNAL
# @DESCRIPTION:
# Per-implementation install phase called via python_foreach_impl.
_python-wheel_install_impl() {
	local wheel=$(_python-wheel_find_wheel)
	python-wheel_install_file "${wheel}"

	if declare -f python_install_post >/dev/null; then
		python_install_post
	fi

	_python-wheel_wrap_scripts "${EPREFIX}/usr/bin"
	python_optimize "${D%/}$(python_get_sitedir)"
}

python-wheel_src_unpack() {
	debug-print-function ${FUNCNAME} "${@}"
	mkdir -p "${S}" || die
	local f
	for f in ${A}; do
		if [[ ${f} != *.whl ]]; then
			unpack "${f}"
		fi
	done
}

python-wheel_src_prepare() {
	debug-print-function ${FUNCNAME} "${@}"
	default
}

python-wheel_src_compile() {
	debug-print-function ${FUNCNAME} "${@}"
	:
}

python-wheel_src_install() {
	debug-print-function ${FUNCNAME} "${@}"

	if [[ ! ${PYTHON_WHEEL_SINGLE_IMPL} ]]; then
		python_foreach_impl _python-wheel_install_impl
	else
		_python-wheel_install_impl
	fi

	if declare -f python_install_all >/dev/null; then
		python_install_all
	else
		einstalldocs
	fi
}

_PYTHON_WHEEL=1
fi
