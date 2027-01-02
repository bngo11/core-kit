/*
 * gnome-session-ctl.c - GNOME 50/51 session controller for user dinit
 *
 * Adapted from gnome-session tools/gnome-session-ctl.c and
 * swagtoy/gnome-session-openrc.
 * Licensed under the GNU General Public License v2 or later.
 */

#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <locale.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#include <glib.h>
#include <glib/gi18n.h>
#include <glib/gstdio.h>
#include <glib-unix.h>
#include <gio/gio.h>

#define GSM_SERVICE_DBUS   "org.gnome.SessionManager"
#define GSM_PATH_DBUS      "/org/gnome/SessionManager"
#define GSM_INTERFACE_DBUS "org.gnome.SessionManager"

typedef struct {
	GMainLoop *loop;
	gint fifo_fd;
} MonitorLeader;

static GDBusConnection *
get_session_bus (void)
{
	g_autoptr (GError) error = NULL;
	GDBusConnection *bus = g_bus_get_sync (G_BUS_TYPE_SESSION, NULL, &error);
	if (bus == NULL)
		g_warning ("Could not connect to session bus: %s", error->message);
	return bus;
}

static void
do_signal_init (void)
{
	g_autoptr (GDBusConnection) connection = get_session_bus ();
	if (connection == NULL)
		return;

	/* Retry briefly in case gnome-session-service is still claiming the bus name */
	for (int attempt = 0; attempt < 20; attempt++) {
		g_autoptr (GError) error = NULL;
		g_autoptr (GVariant) reply = g_dbus_connection_call_sync (
			connection,
			GSM_SERVICE_DBUS,
			GSM_PATH_DBUS,
			GSM_INTERFACE_DBUS,
			"Initialized",
			NULL,
			NULL,
			G_DBUS_CALL_FLAGS_NO_AUTO_START,
			-1, NULL, &error);

		if (error == NULL)
			return;

		if (attempt == 19)
			g_warning ("Failed to call Initialized on %s: %s", GSM_SERVICE_DBUS, error->message);
		else
			g_usleep (250 * 1000);
	}
}

static void
stop_gnome_session_target (void)
{
	g_autofree char *target_path = g_build_filename (
		g_get_user_runtime_dir (), "gnome-session-target", NULL);
	g_autofree char *target = NULL;
	g_autoptr (GError) error = NULL;

	if (g_file_get_contents (target_path, &target, NULL, NULL) && target != NULL) {
		g_strstrip (target);
	} else {
		g_clear_pointer (&target, g_free);
		target = g_strdup ("gnome-session@gnome");
	}

	gchar *argv[] = {
		"/usr/bin/dinitctl",
		"--no-wait",
		"stop",
		target,
		NULL,
	};

	if (!g_spawn_async (NULL, argv, NULL, G_SPAWN_DEFAULT, NULL, NULL, NULL, &error)) {
		g_warning ("Failed to stop %s via dinitctl: %s",
		           target, error ? error->message : "unknown error");
	}
}

static gboolean
monitor_term_signal_cb (gpointer user_data)
{
	MonitorLeader *data = user_data;
	g_main_loop_quit (data->loop);
	return G_SOURCE_REMOVE;
}

static gboolean
leader_fifo_io_cb (gint         fd,
                   GIOCondition condition,
                   gpointer     user_data)
{
	MonitorLeader *data = user_data;

	if (condition & G_IO_IN) {
		char buf[1];
		ssize_t n = read (fd, buf, sizeof (buf));
		(void) n;
		g_main_loop_quit (data->loop);
		return G_SOURCE_REMOVE;
	}

	if (condition & G_IO_HUP) {
		g_main_loop_quit (data->loop);
		return G_SOURCE_REMOVE;
	}

	return G_SOURCE_CONTINUE;
}

static void
do_monitor_leader (void)
{
	MonitorLeader data = { .loop = g_main_loop_new (NULL, TRUE), .fifo_fd = -1 };
	g_autofree char *fifo_name = g_build_filename (
		g_get_user_runtime_dir (), "gnome-session-leader-fifo", NULL);

	if (mkfifo (fifo_name, 0600) < 0 && errno != EEXIST)
		g_warning ("Error creating FIFO %s: %s", fifo_name, g_strerror (errno));

	data.fifo_fd = g_open (fifo_name, O_RDONLY | O_CLOEXEC, 0600);
	if (data.fifo_fd >= 0) {
		struct stat buf;
		if (fstat (data.fifo_fd, &buf) < 0 || !S_ISFIFO (buf.st_mode)) {
			g_warning ("Unable to monitor session leader: %s is not a FIFO", fifo_name);
			close (data.fifo_fd);
			data.fifo_fd = -1;
		} else {
			g_unix_fd_add (data.fifo_fd, G_IO_HUP | G_IO_IN, leader_fifo_io_cb, &data);
		}
	} else {
		g_warning ("Unable to open leader FIFO %s: %s", fifo_name, g_strerror (errno));
	}

	g_unix_signal_add (SIGTERM, monitor_term_signal_cb, &data);
	g_unix_signal_add (SIGINT, monitor_term_signal_cb, &data);

	g_main_loop_run (data.loop);

	if (data.fifo_fd >= 0)
		close (data.fifo_fd);
	g_main_loop_unref (data.loop);
}

int
main (int argc, char *argv[])
{
	g_autoptr (GError) error = NULL;
	static gboolean opt_shutdown = FALSE;
	static gboolean opt_monitor = FALSE;
	static gboolean opt_signal_init = FALSE;

	static const GOptionEntry options[] = {
		{ "shutdown", '\0', 0, G_OPTION_ARG_NONE, &opt_shutdown,
		  N_("Stop the active GNOME user dinit session"), NULL },
		{ "monitor", '\0', 0, G_OPTION_ARG_NONE, &opt_monitor,
		  N_("Monitor leader FIFO and stop GNOME session on exit"), NULL },
		{ "signal-init", '\0', 0, G_OPTION_ARG_NONE, &opt_signal_init,
		  N_("Signal initialization done to gnome-session"), NULL },
		{ NULL },
	};

	GOptionContext *ctx = g_option_context_new ("");
	g_option_context_add_main_entries (ctx, options, NULL);
	if (!g_option_context_parse (ctx, &argc, &argv, &error)) {
		g_warning ("Unable to start: %s", error->message);
		g_option_context_free (ctx);
		return 1;
	}
	g_option_context_free (ctx);

	int count = (opt_shutdown ? 1 : 0) + (opt_monitor ? 1 : 0) + (opt_signal_init ? 1 : 0);
	if (count != 1) {
		g_printerr ("Program needs exactly one parameter (--shutdown, --monitor, or --signal-init)\n");
		return 1;
	}

	if (opt_signal_init) {
		do_signal_init ();
	} else if (opt_monitor) {
		do_monitor_leader ();
		stop_gnome_session_target ();
	} else if (opt_shutdown) {
		stop_gnome_session_target ();
	}

	return 0;
}
