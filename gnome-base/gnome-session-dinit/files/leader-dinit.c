/*
 * leader-dinit.c - GNOME 50/51 session leader for user dinit (turnstile)
 *
 * Adapted from gnome-session leader-systemd.c and swagtoy/gnome-session-openrc.
 * Licensed under the GNU General Public License v2 or later.
 */

#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <pwd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/syslog.h>
#include <unistd.h>

#include <glib.h>
#include <glib/gstdio.h>
#include <glib-unix.h>
#include <gio/gio.h>

typedef struct {
	GMainLoop *loop;
	char *target;
	int fifo_fd;
} Leader;

static void
leader_clear (Leader *ctx)
{
	g_clear_pointer (&ctx->loop, g_main_loop_unref);
	g_clear_pointer (&ctx->target, g_free);
	if (ctx->fifo_fd >= 0) {
		close (ctx->fifo_fd);
		ctx->fifo_fd = -1;
	}
}

G_DEFINE_AUTO_CLEANUP_CLEAR_FUNC (Leader, leader_clear)

static void
debug_logger (const gchar   *log_domain,
              GLogLevelFlags log_level,
              const gchar   *message,
              gpointer       user_data)
{
	(void) log_domain;
	(void) log_level;
	(void) user_data;
	fprintf (stderr, "gnome-session-dinit: %s\n", message);
	syslog (LOG_INFO, "gnome-session-dinit: %s", message);
}

static gboolean
spawn_dinitctl (const char *action,
                const char *target,
                gboolean    sync_wait,
                GError    **error)
{
	gchar *argv[] = {
		"/usr/bin/dinitctl",
		"--no-wait",
		(gchar *) action,
		(gchar *) target,
		NULL,
	};

	if (sync_wait) {
		gint status = 0;
		return g_spawn_sync (NULL, argv, NULL, G_SPAWN_DEFAULT,
		                     NULL, NULL, NULL, NULL, &status, error);
	}

	return g_spawn_async (NULL, argv, NULL, G_SPAWN_DEFAULT,
	                      NULL, NULL, NULL, error);
}

static void
try_load_gdm_dconf_profile (const char *user,
                            char      **session_name)
{
	if (g_strcmp0 (g_getenv ("DCONF_PROFILE"), "gdm") == 0) {
		g_autoptr (GSettings) settings = g_settings_new ("org.gnome.desktop.session");
		g_free (*session_name);
		*session_name = g_settings_get_string (settings, "session-name");
		return;
	}

	if (g_strcmp0 (*session_name, "gnome") != 0)
		return;

	if (g_strcmp0 (user, "gdm-greeter") != 0 &&
	    !g_str_has_prefix (user, "gdm-greeter-"))
		return;

	g_autofree char *filename = g_strdup_printf ("/run/gdm/home/%s/.config/environment.d/gdm.conf", user);
	g_autofree char *contents = NULL;
	g_autoptr (GError) error = NULL;

	if (!g_file_get_contents (filename, &contents, NULL, &error)) {
		g_warning ("Could not read %s: %s", filename, error->message);
		return;
	}

	g_auto (GStrv) lines = g_strsplit (contents, "\n", -1);
	for (gsize i = 0; lines[i] != NULL; i++) {
		g_strstrip (lines[i]);
		if (g_str_has_prefix (lines[i], "DCONF_PROFILE=")) {
			const char *val = lines[i] + strlen ("DCONF_PROFILE=");
			g_setenv ("DCONF_PROFILE", val, TRUE);
			break;
		}
	}

	if (g_strcmp0 (g_getenv ("DCONF_PROFILE"), "gdm") == 0) {
		g_autoptr (GSettings) settings = g_settings_new ("org.gnome.desktop.session");
		g_free (*session_name);
		*session_name = g_settings_get_string (settings, "session-name");
		g_info ("Resolved GDM greeter session-name: %s", *session_name);
	}
}

static void
export_session_environment (void)
{
	static const char *const env_vars[] = {
		"DISPLAY",
		"WAYLAND_DISPLAY",
		"XDG_SESSION_TYPE",
		"XDG_SESSION_CLASS",
		"XDG_SESSION_ID",
		"XDG_CURRENT_DESKTOP",
		"XDG_MENU_PREFIX",
		"XDG_SEAT",
		"XDG_VTNR",
		"XDG_DATA_DIRS",
		"XDG_CONFIG_DIRS",
		"XDG_CONFIG_HOME",
		"XDG_RUNTIME_DIR",
		"DCONF_PROFILE",
		"GDM_LANG",
		"LANG",
		"LC_ALL",
		"GNOME_SHELL_SESSION_MODE",
		"QT_QPA_PLATFORM",
		"DBUS_SESSION_BUS_ADDRESS",
		"PATH",
		"HOME",
		"USER",
		NULL,
	};

	g_autoptr (GPtrArray) dinit_argv = g_ptr_array_new_with_free_func (g_free);
	g_autoptr (GPtrArray) dbus_argv = g_ptr_array_new_with_free_func (g_free);

	g_ptr_array_add (dinit_argv, g_strdup ("/usr/bin/dinitctl"));
	g_ptr_array_add (dinit_argv, g_strdup ("setenv"));

	g_ptr_array_add (dbus_argv, g_strdup ("/usr/bin/dbus-update-activation-environment"));

	gsize added = 0;
	for (gsize i = 0; env_vars[i] != NULL; i++) {
		const char *val = g_getenv (env_vars[i]);
		if (val != NULL && val[0] != '\0') {
			g_ptr_array_add (dinit_argv, g_strdup_printf ("%s=%s", env_vars[i], val));
			g_ptr_array_add (dbus_argv, g_strdup_printf ("%s=%s", env_vars[i], val));
			added++;
		}
	}

	if (added == 0)
		return;

	g_ptr_array_add (dinit_argv, NULL);
	g_ptr_array_add (dbus_argv, NULL);

	g_autoptr (GError) error = NULL;
	gint status = 0;
	if (!g_spawn_sync (NULL, (gchar **) dinit_argv->pdata, NULL, G_SPAWN_DEFAULT,
	                   NULL, NULL, NULL, NULL, &status, &error)) {
		g_warning ("dinitctl setenv failed: %s", error->message);
		g_clear_error (&error);
	}

	if (g_file_test ("/usr/bin/dbus-update-activation-environment", G_FILE_TEST_IS_EXECUTABLE)) {
		if (!g_spawn_sync (NULL, (gchar **) dbus_argv->pdata, NULL, G_SPAWN_DEFAULT,
		                   NULL, NULL, NULL, NULL, &status, &error)) {
			g_warning ("dbus-update-activation-environment failed: %s", error->message);
			g_clear_error (&error);
		}
	}
}

static gboolean
leader_term_or_int_signal_cb (gpointer data)
{
	Leader *ctx = data;

	g_info ("Session termination requested");

	if (ctx->fifo_fd < 0 || write (ctx->fifo_fd, "S", 1) < 0) {
		g_warning ("Failed to signal shutdown via FIFO (%s); stopping target directly",
		           g_strerror (errno));
		g_autoptr (GError) error = NULL;
		spawn_dinitctl ("stop", ctx->target, FALSE, &error);
		g_main_loop_quit (ctx->loop);
	}

	return G_SOURCE_REMOVE;
}

static gboolean
monitor_hangup_cb (gint         fd,
                   GIOCondition condition,
                   gpointer     user_data)
{
	(void) fd;
	(void) condition;
	Leader *ctx = user_data;
	g_main_loop_quit (ctx->loop);
	return G_SOURCE_REMOVE;
}

int
main (int argc, char **argv)
{
	g_log_set_default_handler (debug_logger, NULL);

	g_autoptr (GError) error = NULL;
	g_auto (Leader) ctx = { .loop = NULL, .target = NULL, .fifo_fd = -1 };
	g_autofree char *session_name = NULL;
	g_autofree char *fifo_path = NULL;
	g_autofree char *target_path = NULL;
	struct stat statbuf;

	if (argc < 2)
		g_error ("No session name was specified");

	session_name = g_strdup (argv[1]);

	const char *user = g_getenv ("USER");
	if (user == NULL || user[0] == '\0') {
		struct passwd *pw = getpwuid (getuid ());
		user = (pw != NULL && pw->pw_name != NULL) ? pw->pw_name : "gdm-greeter";
	}
	g_info ("Starting GNOME dinit leader for user=%s session=%s", user, session_name);

	try_load_gdm_dconf_profile (user, &session_name);

	const char *runtime_dir = g_get_user_runtime_dir ();
	if (g_getenv ("DBUS_SESSION_BUS_ADDRESS") == NULL) {
		g_autofree char *bus_addr = g_strdup_printf ("unix:path=%s/bus", runtime_dir);
		g_setenv ("DBUS_SESSION_BUS_ADDRESS", bus_addr, TRUE);
	}

	/* Propagate session environment into user dinit before starting units */
	export_session_environment ();

	ctx.target = g_strdup_printf ("gnome-session@%s", session_name);
	ctx.loop = g_main_loop_new (NULL, FALSE);

	/* Record active target name for gnome-session-ctl --monitor / --shutdown */
	target_path = g_build_filename (runtime_dir, "gnome-session-target", NULL);
	if (!g_file_set_contents (target_path, ctx.target, -1, &error)) {
		g_warning ("Could not write %s: %s", target_path, error->message);
		g_clear_error (&error);
	}

	/* Create leader FIFO before starting user target */
	fifo_path = g_build_filename (runtime_dir, "gnome-session-leader-fifo", NULL);
	if (mkfifo (fifo_path, 0600) < 0 && errno != EEXIST)
		g_warning ("Failed to create leader FIFO %s: %s", fifo_path, g_strerror (errno));

	g_message ("Starting user dinit target: %s", ctx.target);
	if (!spawn_dinitctl ("start", ctx.target, FALSE, &error))
		g_error ("Failed to start %s: %s", ctx.target, error ? error->message : "unknown error");

	/* Blocks until gnome-session-monitor opens the read end of the FIFO */
	ctx.fifo_fd = g_open (fifo_path, O_WRONLY | O_CLOEXEC, 0600);
	if (ctx.fifo_fd < 0)
		g_error ("Failed to open leader FIFO %s: %s", fifo_path, g_strerror (errno));
	if (fstat (ctx.fifo_fd, &statbuf) < 0 || !S_ISFIFO (statbuf.st_mode))
		g_error ("Leader path %s is not a FIFO", fifo_path);

	g_unix_fd_add (ctx.fifo_fd, G_IO_HUP, monitor_hangup_cb, &ctx);
	g_unix_signal_add (SIGHUP, leader_term_or_int_signal_cb, &ctx);
	g_unix_signal_add (SIGTERM, leader_term_or_int_signal_cb, &ctx);
	g_unix_signal_add (SIGINT, leader_term_or_int_signal_cb, &ctx);

	g_main_loop_run (ctx.loop);
	return 0;
}
