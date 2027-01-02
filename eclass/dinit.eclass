# Distributed under the terms of the GNU General Public License v2

# @ECLASS: dinit.eclass
# @MAINTAINER:
# core-kit
# @SUPPORTED_EAPIS: 6 7 8
# @BLURB: Helper functions to install Chimera-style dinit service files
# @DESCRIPTION:
# This eclass provides helper functions to install system and user service
# definitions and helper scripts for sys-apps/dinit using the Chimera-style
# layout:
#   - Package system services:      /usr/lib/dinit.d
#   - Package user services:        /usr/lib/dinit.d/user
#   - Vendor default enabled links: /usr/lib/dinit.d/boot.d (and user/boot.d)
#   - Helper scripts:               /usr/libexec/dinit
#   - Admin overrides & enables:    /etc/dinit.d (untouched by packages)
#
# Ebuilds should install dinit service files unconditionally (just like
# doinitd), so users can switch or dual-boot init systems without rebuilding
# every daemon package.
#
# @EXAMPLE:
# @CODE
# inherit dinit
#
# src_install() {
#	default
#	dinit_doservice "${FILESDIR}"/mydaemon.dinit
#	# or with renaming:
#	dinit_newservice "${FILESDIR}"/mydaemon.dinit mydaemon
# }
# @CODE

case ${EAPI:-0} in
	6|7|8) ;;
	*) die "${ECLASS}: EAPI ${EAPI:-0} not supported" ;;
esac

if [[ -z ${_DINIT_ECLASS} ]]; then
_DINIT_ECLASS=1

# @FUNCTION: _dinit_get_systemdir
# @INTERNAL
# @DESCRIPTION:
# Get unprefixed package system service directory.
_dinit_get_systemdir() {
	echo "/usr/lib/dinit.d"
}

# @FUNCTION: dinit_get_systemdir
# @DESCRIPTION:
# Output the path for package-installed dinit system services (not including
# ${D}).
dinit_get_systemdir() {
	debug-print-function ${FUNCNAME} "${@}"
	echo "${EPREFIX}$(_dinit_get_systemdir)"
}

# @FUNCTION: _dinit_get_userdir
# @INTERNAL
# @DESCRIPTION:
# Get unprefixed package user service directory.
_dinit_get_userdir() {
	echo "/usr/lib/dinit.d/user"
}

# @FUNCTION: dinit_get_userdir
# @DESCRIPTION:
# Output the path for package-installed dinit user services (not including
# ${D}).
dinit_get_userdir() {
	debug-print-function ${FUNCNAME} "${@}"
	echo "${EPREFIX}$(_dinit_get_userdir)"
}

# @FUNCTION: _dinit_get_bootdir
# @INTERNAL
# @DESCRIPTION:
# Get unprefixed vendor default boot.d directory for system services.
_dinit_get_bootdir() {
	echo "/usr/lib/dinit.d/boot.d"
}

# @FUNCTION: dinit_get_bootdir
# @DESCRIPTION:
# Output the path for vendor default enabled system service symlinks
# (not including ${D}).
dinit_get_bootdir() {
	debug-print-function ${FUNCNAME} "${@}"
	echo "${EPREFIX}$(_dinit_get_bootdir)"
}

# @FUNCTION: _dinit_get_user_bootdir
# @INTERNAL
# @DESCRIPTION:
# Get unprefixed vendor default boot.d directory for user services.
_dinit_get_user_bootdir() {
	echo "/usr/lib/dinit.d/user/boot.d"
}

# @FUNCTION: dinit_get_user_bootdir
# @DESCRIPTION:
# Output the path for vendor default enabled user service symlinks
# (not including ${D}).
dinit_get_user_bootdir() {
	debug-print-function ${FUNCNAME} "${@}"
	echo "${EPREFIX}$(_dinit_get_user_bootdir)"
}

# @FUNCTION: _dinit_get_scriptdir
# @INTERNAL
# @DESCRIPTION:
# Get unprefixed dinit helper script directory.
_dinit_get_scriptdir() {
	echo "/usr/libexec/dinit"
}

# @FUNCTION: dinit_get_scriptdir
# @DESCRIPTION:
# Output the path for executable dinit helper scripts (not including ${D}).
dinit_get_scriptdir() {
	debug-print-function ${FUNCNAME} "${@}"
	echo "${EPREFIX}$(_dinit_get_scriptdir)"
}

# @FUNCTION: dinit_doservice
# @USAGE: <service>...
# @DESCRIPTION:
# Install dinit system service file(s) into /usr/lib/dinit.d.
dinit_doservice() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -ge 1 ]] || die "Usage: ${FUNCNAME} <service>..."

	(
		insopts -m 0644
		insinto "$(_dinit_get_systemdir)"
		doins "${@}"
	)
}

# @FUNCTION: dinit_newservice
# @USAGE: <src-file> <new-name>
# @DESCRIPTION:
# Install a dinit system service file into /usr/lib/dinit.d with a new name.
dinit_newservice() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -eq 2 ]] || die "Usage: ${FUNCNAME} <src-file> <new-name>"

	(
		insopts -m 0644
		insinto "$(_dinit_get_systemdir)"
		newins "${@}"
	)
}

# @FUNCTION: dinit_douser
# @USAGE: <service>...
# @DESCRIPTION:
# Install dinit user service file(s) into /usr/lib/dinit.d/user.
dinit_douser() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -ge 1 ]] || die "Usage: ${FUNCNAME} <service>..."

	(
		insopts -m 0644
		insinto "$(_dinit_get_userdir)"
		doins "${@}"
	)
}

# @FUNCTION: dinit_newuser
# @USAGE: <src-file> <new-name>
# @DESCRIPTION:
# Install a dinit user service file into /usr/lib/dinit.d/user with a new name.
dinit_newuser() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -eq 2 ]] || die "Usage: ${FUNCNAME} <src-file> <new-name>"

	(
		insopts -m 0644
		insinto "$(_dinit_get_userdir)"
		newins "${@}"
	)
}

# @FUNCTION: dinit_doscript
# @USAGE: <script>...
# @DESCRIPTION:
# Install executable dinit helper script(s) into /usr/libexec/dinit.
dinit_doscript() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -ge 1 ]] || die "Usage: ${FUNCNAME} <script>..."

	(
		exeopts -m 0755
		exeinto "$(_dinit_get_scriptdir)"
		doexe "${@}"
	)
}

# @FUNCTION: dinit_newscript
# @USAGE: <src-file> <new-name>
# @DESCRIPTION:
# Install an executable dinit helper script into /usr/libexec/dinit with a
# new name.
dinit_newscript() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -eq 2 ]] || die "Usage: ${FUNCNAME} <src-file> <new-name>"

	(
		exeopts -m 0755
		exeinto "$(_dinit_get_scriptdir)"
		newexe "${@}"
	)
}

# @FUNCTION: dinit_enable
# @USAGE: <service>...
# @DESCRIPTION:
# Enable system service(s) by default in /usr/lib/dinit.d/boot.d.
# Intended for essential core services (e.g. dbus, turnstiled, early boot).
# Normal daemons should be enabled by the administrator via `dinitctl enable`.
dinit_enable() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -ge 1 ]] || die "Usage: ${FUNCNAME} <service>..."

	local bootdir="$(_dinit_get_bootdir)"
	local svc target
	for svc in "${@}"; do
		if [[ ${svc} == *@* ]]; then
			target="../${svc%%@*}@"
		else
			target="../${svc}"
		fi
		dosym "${target}" "${bootdir}/${svc}"
	done
}

# @FUNCTION: dinit_enable_user
# @USAGE: <service>...
# @DESCRIPTION:
# Enable user service(s) by default in /usr/lib/dinit.d/user/boot.d.
dinit_enable_user() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ ${#} -ge 1 ]] || die "Usage: ${FUNCNAME} <service>..."

	local bootdir="$(_dinit_get_user_bootdir)"
	local svc target
	for svc in "${@}"; do
		if [[ ${svc} == *@* ]]; then
			target="../${svc%%@*}@"
		else
			target="../${svc}"
		fi
		dosym "${target}" "${bootdir}/${svc}"
	done
}

# @FUNCTION: dinit_is_running
# @DESCRIPTION:
# Return 0 if dinit is currently running as PID 1 (control socket present),
# otherwise return 1. Useful in pkg_postinst for status hints.
dinit_is_running() {
	debug-print-function ${FUNCNAME} "${@}"
	[[ -S /run/dinitctl ]] || [[ -r /proc/1/comm && $(< /proc/1/comm) == "dinit" ]]
}

fi
