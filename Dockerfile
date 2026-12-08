# =============================================================================
#  legacy-ipmi-desktop
#  Debian-Desktop im Browser (noVNC) mit Java 8 + Java Web Start (IcedTea-Web),
#  vorkonfiguriert fuer die iKVM-Konsole alter Supermicro-IPMIs (X8/X9, ~2014).
#
#  Aufbau dieser Datei (von oben nach unten):
#    1. Debian-Pakete   (VNC, noVNC, GNOME-Desktop, Firefox, Werkzeuge)
#       + GNOME-Sitzung ohne Hardware-Dienste (config/gnome-ipmi.session)
#    2. Java 8          (Eclipse Temurin JRE, als Archiv von GitHub)
#    3. Java Web Start  (IcedTea-Web, als Archiv von GitHub)
#    3b. Firefox 3.6    (alter Browser von 2010, 32 Bit, von Mozilla)
#    4. Konfiguration   (alles aus ./config, ./scripts, ./selbsttest)
#    5. Benutzer + Start
#
#  Versionen aktualisieren: nur die ARG-Zeilen unten anpassen.
# =============================================================================
# Bewusst NICHT "bookworm-slim": slim loescht bei jeder Paketinstallation alle
# Uebersetzungen (/usr/share/locale), dann waere GNOME nur englisch.
FROM debian:bookworm

# --- Versionen ---------------------------------------------------------------
# Temurin 8 Releases:  https://github.com/adoptium/temurin8-binaries/releases
# Die SHA256 steht dort jeweils in der Datei "<archiv>.sha256.txt".
ARG TEMURIN_TAG=jdk8u512-b09
ARG TEMURIN_FILE=OpenJDK8U-jre_x64_linux_hotspot_8u512b09.tar.gz
ARG TEMURIN_SHA256=57468dc8bfd71dd0578d9717e63a8c13b9efe0a2f2c85c2a13966d1c0f9b1e5f
# IcedTea-Web Releases: https://github.com/AdoptOpenJDK/IcedTea-Web/releases
# Die SHA256 steht dort in "icedtea-web-<version>.linux.bin.zip.sha256.txt".
ARG ICEDTEA_WEB_VERSION=1.8.8
ARG ICEDTEA_WEB_SHA256=5f7ce19e17637de3576bc7dce9545d229fb635cf5f6f67d19dc85653f21e0778
# Alter Firefox: https://ftp.mozilla.org/pub/firefox/releases/  (nur 32 Bit, "linux-i686")
# SHA256 selbst berechnet; gegengeprueft mit Mozillas SHA1SUMS im Release-Ordner.
ARG FIREFOX_OLD_VERSION=3.6.9
ARG FIREFOX_OLD_SHA256=783efd76b2c9119809c1444a140f71b775fc64dab46f6c4311c5b0da1abec634
# Alte Schrift-Bibliothek Pango 1.42 (Debian 10) nur fuer Firefox 3.6, siehe 3b.
# SHA256 aus https://archive.debian.org/debian/dists/buster/main/binary-i386/Packages.gz
ARG PANGO_OLD_VERSION=1.42.4-8~deb10u1
ARG PANGO_OLD_SHA256_PANGO=02d09e00d6e919f6be20017f78786ed80eac0150b1fa6ba76058852bfc690380
ARG PANGO_OLD_SHA256_PANGOFT2=f878758d434178ffc9b5f0a79eed23d8d5e9aa339a172fc5de6dab43651b0dbe
ARG PANGO_OLD_SHA256_PANGOCAIRO=5a2ce1fc5cf510ff3d9cd893355b84444a751b3f04a742d4aca6b40e0746d7fa

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=de_DE.UTF-8 \
    TZ=Europe/Berlin

# --- 1. Debian-Pakete --------------------------------------------------------
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      # VNC-Server (stellt gleich das X-Display bereit) und noVNC fuer den Browser
      tigervnc-standalone-server tigervnc-tools novnc python3-websockify \
      # GNOME-Desktop (X11-Sitzung) mit Terminal, Dateimanager, Einstellungen, Editor
      gnome-session gnome-shell gnome-settings-daemon gnome-control-center \
      gnome-terminal nautilus gnome-text-editor zenity \
      adwaita-icon-theme librsvg2-common gnome-backgrounds fonts-cantarell \
      dbus-x11 at-spi2-core xdg-user-dirs \
      # OpenGL per CPU (GNOME Shell braucht OpenGL, eine GPU ist nicht noetig)
      libgl1-mesa-dri \
      # .jnlp-Dateien per Doppelklick, deutsche Sprache
      shared-mime-info desktop-file-utils xdg-utils locales \
      # Browser fuer die IPMI-Weboberflaeche (deutsch)
      firefox-esr firefox-esr-l10n-de \
      # Werkzeuge (Download, Entpacken, TLS-Diagnose, Netzwerk-Check)
      curl ca-certificates unzip openssl iputils-ping netcat-openbsd procps tzdata \
      # Schriften + Bibliotheken, die Java fuer Fenster (AWT/Swing) braucht
      fonts-dejavu-core fontconfig libxrender1 libxtst6 libxi6 libxext6 \
 && rm -rf /var/lib/apt/lists/* \
 && localedef -i de_DE -f UTF-8 de_DE.UTF-8

# --- 2. Java 8 (Temurin JRE) nach /opt/java -----------------------------------
RUN curl -fsSL -o /tmp/jre.tar.gz \
      "https://github.com/adoptium/temurin8-binaries/releases/download/${TEMURIN_TAG}/${TEMURIN_FILE}" \
 && echo "${TEMURIN_SHA256}  /tmp/jre.tar.gz" | sha256sum -c - \
 && mkdir -p /opt/java \
 && tar -xzf /tmp/jre.tar.gz -C /opt/java --strip-components=1 \
 && rm /tmp/jre.tar.gz

# --- 3. IcedTea-Web (javaws) nach /opt/icedtea-web -----------------------------
RUN curl -fsSL -o /tmp/itw.zip \
      "https://github.com/AdoptOpenJDK/IcedTea-Web/releases/download/icedtea-web-${ICEDTEA_WEB_VERSION}/icedtea-web-${ICEDTEA_WEB_VERSION}.linux.bin.zip" \
 && echo "${ICEDTEA_WEB_SHA256}  /tmp/itw.zip" | sha256sum -c - \
 && unzip -q /tmp/itw.zip -d /tmp/itw \
 && mv /tmp/itw/icedtea-web-image /opt/icedtea-web \
 && rm -rf /tmp/itw /tmp/itw.zip \
 && ln -s /opt/icedtea-web/bin/javaws         /usr/local/bin/javaws \
 && ln -s /opt/icedtea-web/bin/itweb-settings /usr/local/bin/itweb-settings \
 && ln -s /opt/java/bin/java                  /usr/local/bin/java

# --- 3b. Firefox 3.6 (2010) nach /opt/firefox-3.6 -----------------------------
# Allrounder fuer alte Weboberflaechen (IPMI, Switches, Router ...), die in
# aktuellen Browsern gar nicht mehr gehen.
# Mozilla hat 3.6 fuer Linux nur als 32-Bit-Version gebaut, daher die
# 32-Bit-Bibliotheken (":i386"). Die zwei GNOME-Erweiterungen von Firefox
# brauchen Bibliotheken, die Debian 12 nicht mehr hat; ohne sie laeuft er normal.
RUN dpkg --add-architecture i386 \
 && apt-get update \
 && apt-get install -y --no-install-recommends bzip2 \
      libc6:i386 libstdc++6:i386 libgtk2.0-0:i386 libdbus-glib-1-2:i386 \
      libxt6:i386 libasound2:i386 \
 && rm -rf /var/lib/apt/lists/* \
 && curl -fsSL -o /tmp/ff.tar.bz2 \
      "https://ftp.mozilla.org/pub/firefox/releases/${FIREFOX_OLD_VERSION}/linux-i686/de/firefox-${FIREFOX_OLD_VERSION}.tar.bz2" \
 && echo "${FIREFOX_OLD_SHA256}  /tmp/ff.tar.bz2" | sha256sum -c - \
 && tar -xjf /tmp/ff.tar.bz2 -C /opt \
 && mv /opt/firefox /opt/firefox-3.6 \
 && rm -f /tmp/ff.tar.bz2 /opt/firefox-3.6/components/libmozgnome.so /opt/firefox-3.6/components/libnkgnomevfs.so

# Firefox 3.6 baut auf dem Aufbau von Pango bis 1.42 auf. Mit dem neueren Pango
# aus Debian 12 bleiben alle Beschriftungen leer (Log: "gfxPangoFontMap ... smaller
# than the parent type"). Darum bekommt nur er Pango 1.42 aus Debian 10 in
# /opt/firefox-3.6/pango-1.42; das Startskript firefox-3.6 setzt LD_LIBRARY_PATH.
RUN mkdir -p /tmp/pango /opt/firefox-3.6/pango-1.42 && cd /tmp/pango \
 && base="https://archive.debian.org/debian/pool/main/p/pango1.0" \
 && curl -fsSLO "$base/libpango-1.0-0_${PANGO_OLD_VERSION}_i386.deb" \
 && curl -fsSLO "$base/libpangoft2-1.0-0_${PANGO_OLD_VERSION}_i386.deb" \
 && curl -fsSLO "$base/libpangocairo-1.0-0_${PANGO_OLD_VERSION}_i386.deb" \
 && printf '%s  %s\n' \
      "$PANGO_OLD_SHA256_PANGO"      "libpango-1.0-0_${PANGO_OLD_VERSION}_i386.deb" \
      "$PANGO_OLD_SHA256_PANGOFT2"   "libpangoft2-1.0-0_${PANGO_OLD_VERSION}_i386.deb" \
      "$PANGO_OLD_SHA256_PANGOCAIRO" "libpangocairo-1.0-0_${PANGO_OLD_VERSION}_i386.deb" \
    | sha256sum -c - \
 && for f in *.deb; do dpkg-deb -x "$f" x; done \
 && cp -a x/usr/lib/i386-linux-gnu/libpango*.so* /opt/firefox-3.6/pango-1.42/ \
 && cd / && rm -rf /tmp/pango

# Java findet die gelockerten Sicherheitsregeln ueber JAVA_TOOL_OPTIONS.
# Das gilt fuer JEDEN Java-Start im Container (javaws, iKVM-Viewer, java -jar ...).
ENV JAVA_HOME=/opt/java \
    JAVA_TOOL_OPTIONS="-Djava.security.properties=/etc/ipmi-java/java-security-legacy.properties -Djdk.tls.client.protocols=SSLv3,TLSv1,TLSv1.1,TLSv1.2 -Dhttps.protocols=SSLv3,TLSv1,TLSv1.1,TLSv1.2"

# --- 4. Konfiguration ----------------------------------------------------------
# Java: gelockerte Algorithmen/TLS-Versionen (ergaenzt die Original-java.security)
COPY config/java-security-legacy.properties /etc/ipmi-java/
# Firefox: alte TLS-Versionen erlauben, .jnlp direkt mit javaws oeffnen
COPY config/firefox-prefs.js       /usr/lib/firefox-esr/defaults/pref/ipmi-legacy.js
COPY config/firefox-policies.json  /usr/lib/firefox-esr/distribution/policies.json
# GNOME: keine Animationen/Sperre, deutsches Layout, angeheftete Programme
COPY config/gnome-einstellungen.gschema.override /usr/share/glib-2.0/schemas/90-ipmi.gschema.override
# GNOME: eigene Sitzung ohne die Dienste, die im Container nicht laufen (siehe Datei).
# Deren Autostart-Eintraege entfernen, ebenso den Datei-Indexer (kostet nur CPU).
COPY config/gnome-ipmi.session /usr/share/gnome-session/sessions/ipmi.session
RUN cd /etc/xdg/autostart \
 && rm -f org.gnome.SettingsDaemon.Power.desktop org.gnome.SettingsDaemon.UsbProtection.desktop \
          org.gnome.SettingsDaemon.Wacom.desktop org.gnome.SettingsDaemon.Smartcard.desktop \
          org.gnome.SettingsDaemon.Rfkill.desktop org.gnome.SettingsDaemon.Wwan.desktop \
          org.gnome.SettingsDaemon.Sharing.desktop org.gnome.SettingsDaemon.PrintNotifications.desktop \
          tracker-miner-fs-3.desktop xdg-user-dirs-kde.desktop
# Programm-Symbole (iKVM, Selbsttest, ...) und "Java Web Start" fuer .jnlp-Dateien
COPY config/starter/ /usr/share/applications/
# Hilfsskripte (start, ipmi-kvm, jnlp-oeffnen, selbsttest)
COPY scripts/ /usr/local/bin/
COPY selbsttest/ /opt/selbsttest/
# http://localhost:6080/ leitet direkt auf den noVNC-Client weiter (verbindet automatisch)
RUN printf '<meta http-equiv="refresh" content="0; url=vnc.html?autoconnect=true&resize=remote">\n' \
      > /usr/share/novnc/index.html

# --- 5. Benutzer ---------------------------------------------------------------
RUN useradd --create-home --shell /bin/bash ipmi
# Vorlagen fuer Dateien im (dauerhaften) Benutzerprofil. start.sh kopiert sie bei
# jedem Start an ihren Platz, siehe dort ("Dauerhafte Daten").
#   icedtea-deployment.properties -> ~/.config/icedtea-web/deployment.properties
#   firefox-3.6-prefs.js          -> ~/.firefox-3.6/user.js
#   firefox-3.6-mimeTypes.rdf     -> ~/.firefox-3.6/mimeTypes.rdf
COPY config/icedtea-deployment.properties config/firefox-3.6-prefs.js \
     config/firefox-3.6-mimeTypes.rdf /etc/ipmi-vorlagen/

# Dauerhafte Daten: docker-compose.yml bindet ein Volume nach ~/.persist ein.
# Die Programme finden ihre Daten ueber Verknuepfungen dorthin. Caches
# (~/.cache) bleiben bewusst draussen, damit das Volume klein bleibt.
#   ~/.config/mozilla      -> Firefox ESR: Passwoerter, Lesezeichen, Ausnahmen
#   ~/.firefox-3.6         -> Firefox 3.6: Profil (Cache liegt in ~/.cache)
#   ~/.config/icedtea-web  -> Java Web Start: Einstellungen, vertraute Zertifikate
#   ~/.config/dconf        -> GNOME-Einstellungen (Tastatur, Dock, ...)
#   ~/.persist/bash_history-> Befehlshistorie im Terminal
RUN cd /home/ipmi \
 && mkdir -p .persist/firefox-esr .persist/firefox-3.6 .persist/icedtea-web .persist/dconf \
             .config Downloads \
 && ln -s ../.persist/firefox-esr .config/mozilla \
 && ln -s .persist/firefox-3.6    .firefox-3.6 \
 && ln -s ../.persist/icedtea-web .config/icedtea-web \
 && ln -s ../.persist/dconf       .config/dconf \
 && echo 'HISTFILE=~/.persist/bash_history' >> .bashrc

# Windows-Zeilenenden (CRLF) entfernen, falls die Dateien unter Windows bearbeitet
# wurden - sonst laufen die Shell-Skripte nicht. Danach ausfuehrbar machen.
RUN sed -i 's/\r$//' /usr/local/bin/start.sh /usr/local/bin/ipmi-kvm /usr/local/bin/jnlp-oeffnen \
                      /usr/local/bin/selbsttest /usr/local/bin/firefox-3.6 \
                      /etc/ipmi-java/* /etc/ipmi-vorlagen/* /usr/share/applications/ipmi-*.desktop \
                      /usr/share/glib-2.0/schemas/90-ipmi.gschema.override \
                      /usr/share/gnome-session/sessions/ipmi.session \
 && glib-compile-schemas /usr/share/glib-2.0/schemas \
 && update-desktop-database /usr/share/applications \
 && chmod 755 /usr/local/bin/start.sh /usr/local/bin/ipmi-kvm /usr/local/bin/jnlp-oeffnen \
              /usr/local/bin/selbsttest /usr/local/bin/firefox-3.6 \
 && chown -hR ipmi:ipmi /home/ipmi

# Der Container startet als root (nur fuer den System-D-Bus), start.sh wechselt
# danach selbst zum Benutzer ipmi. Fuer "docker exec" daher "-u ipmi" angeben.
WORKDIR /home/ipmi

# Bildschirmgroesse. Optional beim Start: -e VNC_PASSWORD=... (sonst kein Passwort)
ENV RESOLUTION=1600x900

# noVNC (Browser): http://localhost:6080/vnc.html
EXPOSE 6080
CMD ["/usr/local/bin/start.sh"]
