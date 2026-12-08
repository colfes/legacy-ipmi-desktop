#!/bin/bash
# =============================================================================
#  Startet den Desktop im Container:
#    Xvnc (VNC-Server + X-Display :1)  ->  GNOME (X11-Sitzung, Software-Rendering)
#    websockify/noVNC                  ->  http://localhost:6080
#  Endet einer der Dienste, endet der Container (Docker startet ihn ggf. neu).
#
#  Das Skript startet als root, richtet die zwei Dinge ein, die GNOME vom
#  System braucht, und laeuft dann als Benutzer "ipmi" weiter.
# =============================================================================
set -e

# --- 0. als root: System-D-Bus starten, dann als Benutzer ipmi weitermachen --
if [ "$(id -u)" = 0 ]; then
    mkdir -p /run/dbus && rm -f /run/dbus/pid
    dbus-daemon --system --fork
    # Ohne dieses Verzeichnis haelt GNOME den Container nicht fuer ein
    # systemd-System und versucht nicht, dessen Anmeldedienst zu nutzen.
    rm -rf /run/systemd/seats
    # Das Volume fuer dauerhafte Daten gehoert dem Benutzer ipmi (wichtig, falls
    # statt des Volumes ein Host-Ordner eingebunden ist).
    chown -R ipmi:ipmi /home/ipmi/.persist
    exec runuser -u ipmi -- env HOME=/home/ipmi USER=ipmi "$0"
fi

# --- Dauerhafte Daten (Volume in ~/.persist, siehe Dockerfile Abschnitt 5) ----
# Unterordner anlegen (bei einem frischen oder aelteren Volume)
mkdir -p ~/.persist/firefox-esr ~/.persist/firefox-3.6 ~/.persist/icedtea-web ~/.persist/dconf
# Firefox 3.6: user.js bei jedem Start erneuern (feste Einstellungen aus dem Image)
cp /etc/ipmi-vorlagen/firefox-3.6-prefs.js ~/.firefox-3.6/user.js
# Nur anlegen, wenn sie fehlen - eigene Aenderungen bleiben so erhalten.
# Zurueck auf den Auslieferungszustand: Datei loeschen, Container neu starten.
[ -e ~/.firefox-3.6/mimeTypes.rdf ] || cp /etc/ipmi-vorlagen/firefox-3.6-mimeTypes.rdf ~/.firefox-3.6/mimeTypes.rdf
[ -e ~/.config/icedtea-web/deployment.properties ] || \
    cp /etc/ipmi-vorlagen/icedtea-deployment.properties ~/.config/icedtea-web/deployment.properties
# Sperrdateien vom letzten Lauf entfernen, sonst meldet Firefox nach einem
# Neustart des Containers "Firefox laeuft bereits".
rm -f ~/.config/mozilla/firefox/*/lock ~/.config/mozilla/firefox/*/.parentlock \
      ~/.firefox-3.6/lock ~/.firefox-3.6/.parentlock

export DISPLAY=:1
VNC_PORT=5901
# noVNC-Adresse: "6080" = alle Schnittstellen im Container (normal),
# "127.0.0.1:6080" = nur lokal (sinnvoll bei network_mode: host unter Linux)
NOVNC_LISTEN="${NOVNC_LISTEN:-6080}"

# Reste eines vorherigen Laufs entfernen (z.B. nach "docker restart")
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1

# --- VNC-Passwort (optional) -------------------------------------------------
if [ -n "$VNC_PASSWORD" ]; then
    mkdir -p ~/.vnc
    echo "$VNC_PASSWORD" | vncpasswd -f > ~/.vnc/passwd
    chmod 600 ~/.vnc/passwd
    VNC_SECURITY=(-SecurityTypes VncAuth -PasswordFile "$HOME/.vnc/passwd")
else
    VNC_SECURITY=(-SecurityTypes None)
fi

# --- 1. VNC-Server (nur im Container erreichbar, nach aussen geht nur noVNC) --
Xvnc "$DISPLAY" -geometry "$RESOLUTION" -depth 24 -rfbport "$VNC_PORT" \
     -localhost yes -AlwaysShared "${VNC_SECURITY[@]}" &

# warten, bis das X-Display bereit ist
for i in $(seq 1 50); do
    [ -e /tmp/.X11-unix/X1 ] && break
    sleep 0.2
done

# --- 2. GNOME ------------------------------------------------------------------
# GNOME braucht ein eigenes Laufzeitverzeichnis und eine D-Bus-Sitzung.
# "--builtin": GNOME ohne systemd starten (im Container gibt es keins).
# "--session=ipmi": schlanke Sitzung ohne Hardware-Dienste
#                   (/usr/share/gnome-session/sessions/ipmi.session).
export XDG_RUNTIME_DIR="/tmp/runtime-$(id -un)"
mkdir -p "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"
export XDG_SESSION_TYPE=x11 XDG_CURRENT_DESKTOP=GNOME XDG_SESSION_DESKTOP=gnome
export LIBGL_ALWAYS_SOFTWARE=1      # OpenGL per CPU (llvmpipe), keine GPU noetig
dbus-launch --exit-with-session gnome-session --builtin --session=ipmi \
    > /tmp/gnome-session.log 2>&1 &

# --- 3. noVNC (Browser-Zugang) ------------------------------------------------
websockify --web /usr/share/novnc "$NOVNC_LISTEN" "localhost:$VNC_PORT" &

echo "Bereit: http://localhost:${NOVNC_LISTEN##*:}  (Bildschirm $RESOLUTION)"

# Container laeuft, solange Xvnc, GNOME und websockify laufen
wait -n
