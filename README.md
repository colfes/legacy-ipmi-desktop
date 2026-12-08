# legacy-ipmi-desktop

legacy-ipmi-desktop reopens the Java consoles and web interfaces of old server
hardware from inside a Docker container. The container runs a GNOME desktop on
Debian 12, and any web browser displays it through noVNC. Inside, Java 8 with
Java Web Start, Firefox ESR, and Firefox 3.6 from 2010 accept what current
software rejects: SSLv3 and TLS 1.0, SHA-1 and MD5 certificates, 1024-bit RSA
keys, and JARs signed with SHA-1.

The project targets the iKVM console of Supermicro X8 and X9 boards (firmware
from around 2014). The same settings open old switches, routers, UPS cards,
and other devices whose web interfaces no longer load in a current browser.

![GNOME desktop in the browser: Firefox 3.6, the self-test output, and the Java Web Start test window](docs/screenshot.png)

> [!WARNING]
> This container switches off security checks on purpose. Use it only for
> hardware you administer, keep noVNC on `127.0.0.1`, and do not sign in to
> internet services from it. Anyone who can open the desktop can also read the
> passwords saved in its browsers.

> [!NOTE]
> **AI disclosure:** Claude, an AI model by Anthropic, wrote all code,
> configuration, and documentation in this repository through Claude Code, and
> built and tested the container. Julian Siebert set the requirements and
> steered the work but wrote none of the code. Read the scripts before
> you run them, as you would with any code from the internet.

## Quick start

You need an x86-64 host, Docker Desktop or Docker Engine with Compose v2, about
3 GB of disk space, and a network route from the host to your devices, for
example through a VPN client on the host.

```bash
git clone https://github.com/colfes/legacy-ipmi-desktop.git
cd legacy-ipmi-desktop
docker compose up -d --build
```

Open **<http://localhost:6080>**. The desktop connects automatically and
adapts to the browser window. The first build takes several minutes. Later
starts take about five seconds.

## Saved data

The Docker volume `legacy-ipmi-desktop-data` keeps your data across restarts,
`docker compose down`, and rebuilds. It holds the profiles of both browsers
with their saved passwords, bookmarks, and certificate exceptions, the trust
decisions and settings of Java Web Start, the GNOME settings, and the shell
history. Caches stay outside, so the volume typically stays below 50 MB.
`docker compose down -v` deletes it together with the container.

Back it up into the current folder, and restore it while the container stops:

```bash
docker run --rm --entrypoint tar -v legacy-ipmi-desktop-data:/data -v "$PWD:/backup" legacy-ipmi-desktop czf /backup/legacy-ipmi-desktop-data.tgz -C /data .
docker run --rm --entrypoint tar -v legacy-ipmi-desktop-data:/data -v "$PWD:/backup" legacy-ipmi-desktop xzf /backup/legacy-ipmi-desktop-data.tgz -C /data
```

The image refreshes the settings of Firefox 3.6 on every start. It adds the
Java Web Start settings and the `.jnlp` mapping of Firefox 3.6 only when no
copy exists yet, so your own changes stay. To restore those defaults, delete
`~/.config/icedtea-web/deployment.properties` or `~/.firefox-3.6/mimeTypes.rdf`
and restart the container.

## Usage

The desktop speaks German and uses a German keyboard by default, so the
launchers below carry German names. Click **Aktivitäten** (Activities) in the
top-left corner to show the dock.

| Launcher | Purpose |
|---|---|
| Firefox ESR | Current browser with TLS 1.0 and old ciphers enabled |
| Firefox 3.6 (2010) | Old browser for interfaces that no longer load anywhere else |
| iKVM-Konsole starten | Signs in to a Supermicro BMC and opens its console |
| .jnlp-Datei öffnen | Opens a `.jnlp` file with Java Web Start |
| Selbsttest | Verifies Java Web Start without real hardware |

The folder `downloads/` appears inside the container as `~/Downloads`. Both
browsers save there, and you can drop `.jnlp` files into it from the host.

### Opening an iKVM console

- **Command line:** `ipmi-kvm 192.0.2.10 ADMIN` asks for the password, signs in
  through `/cgi/login.cgi`, saves the console's `.jnlp` to `~/Downloads`, and
  starts it. This path skips web pages that fail to render.
- **Browser:** open `https://<address>`, accept the certificate, sign in, and
  choose *Remote Control → Console Redirection → Launch Console*. Both Firefox
  versions hand the `.jnlp` to Java Web Start without asking.
- **File:** open a `.jnlp` from `downloads/` with a double-click or
  `javaws ~/Downloads/<file>.jnlp`.

Java Web Start asks twice on the first start. Answer *Ja* (Yes) and
*Ausführen* (Run), and tick the "always trust" box to skip both questions next
time.

### Firefox 3.6

Firefox 3.6.9 opens pages that current browsers refuse: servers that speak
only SSLv3, removed ciphers and key sizes, scripts that call removed functions
such as `showModalDialog`, and browser checks that admit only Firefox 3 or
Internet Explorer. It reaches any address. Most current HTTPS sites fail
because they demand TLS 1.2 or newer certificate authorities, so open those in
Firefox ESR. Mozilla stopped patching Firefox 3.6 in 2012, and it supports no
Java applets or Flash.

## Network

Docker Desktop sends container traffic through the host's network stack, so
routes from a host VPN client reach the container as well. The author uses
NetBird. On Linux, Docker routes through the host's routing table. If the VPN
firewall drops forwarded traffic there, switch to host networking with the
commented lines in `docker-compose.yml`.

Test reachability with `docker exec legacy-ipmi-desktop nc -zv 192.0.2.10 443`. A
Supermicro console needs ports 80 and 443 for the web interface, 5900 for
video and input, and 623 for virtual media. Prefer IP addresses over VPN host
names.

## What the container relaxes

| Change | File |
|---|---|
| Java accepts SSLv3, TLS 1.0 and 1.1, weak ciphers, MD5 and SHA-1 certificates, and SHA-1-signed JARs | `config/java-security-legacy.properties` |
| Java clients offer SSLv3 to TLS 1.2 | `Dockerfile` (`JAVA_TOOL_OPTIONS`) |
| Java Web Start runs unsigned apps and ignores certificate warnings | `config/icedtea-deployment.properties` |
| Firefox ESR accepts TLS 1.0 and old ciphers | `config/firefox-prefs.js` |
| Firefox ESR opens `.jnlp` with Java Web Start | `config/firefox-policies.json` |
| Firefox 3.6 skips updates and opens `.jnlp` with Java Web Start | `config/firefox-3.6-prefs.js`, `config/firefox-3.6-mimeTypes.rdf` |
| `ipmi-kvm` accepts TLS 1.0 and legacy renegotiation | `scripts/ipmi-kvm` |

Most files name their location inside the container in a German header
comment. The original `java.security` stays untouched.

## Configuration

Edit `docker-compose.yml` and run `docker compose up -d`.

| Setting | Default | Meaning |
|---|---|---|
| port mapping | `127.0.0.1:6080:6080` | Host address and port of noVNC |
| `VNC_PASSWORD` | empty | noVNC password; empty disables it |
| `RESOLUTION` | `1600x900` | Initial screen size |
| `cpus`, `LP_NUM_THREADS` | `16` | CPU limit and rendering threads; keep both equal |
| `mem_limit` | `8g` | Memory limit |

GNOME renders on the CPU. Docker Desktop offers containers no OpenGL
acceleration. Idle with Firefox open, the container used about 1 % CPU and
650 MB of memory, and dragging windows used 1 to 1.5 cores.

To switch to English, change `LANG` and the `localedef` line in the
`Dockerfile`, drop `firefox-esr-l10n-de`, set
`sources=[('xkb', 'us')]` in `config/gnome-einstellungen.gschema.override`,
and download Firefox 3.6 from `linux-i686/en-US/`. The same override file sets
the dock favorites.

To update Java, IcedTea-Web, Firefox 3.6, or its Pango library, change the
`ARG` lines at the top of the `Dockerfile`. Each line names its source and
checksum file.

## Self-test

`selbsttest` starts an HTTPS server that speaks only TLS 1.0 with a 1024-bit
RSA certificate signed with SHA-1, then opens a SHA-1-signed test app through
Java Web Start. That combination matches a BMC from 2014. Run it from the dock
or from the host:

```bash
docker exec -u ipmi -e DISPLAY=:1 legacy-ipmi-desktop selbsttest
```

On success, it prints `SELBSTTEST OK` and shows a window titled
*JNLP-Selbsttest*.

## How it works

`scripts/start.sh` starts TigerVNC's `Xvnc` as the X display, a GNOME session,
and `websockify` for noVNC. GNOME normally needs systemd, so the script runs
`gnome-session --builtin` with its own session file,
`config/gnome-ipmi.session`. That file leaves out the components that need
systemd or physical hardware, such as power and USB protection. The volume
mounts at `~/.persist`, and symbolic links from the usual profile folders
point into it. Before GNOME starts, the script copies the default settings
from `/etc/ipmi-vorlagen/` and removes stale Firefox lock files.

Firefox 3.6 needs three workarounds. Mozilla built it for Linux as a 32-bit
program only, so the image adds 32-bit GTK 2 libraries. It draws every label
empty with Debian 12's Pango, so `scripts/firefox-3.6` loads Pango 1.42 from
Debian 10 for this browser alone. Its own `firefox.js` overrides any default
file placed beside it, so the image puts the settings into the profile as
`user.js`.

## Troubleshooting

| Symptom | Fix |
|---|---|
| GNOME shows "Something has gone wrong" | Read `/tmp/gnome-session.log` in the container. |
| Characters come out wrong | The desktop uses a German keyboard layout. See [Configuration](#configuration). |
| The device does not answer | Check the host's VPN and test with `nc` as shown under [Network](#network). |
| A `.jnlp` shows only an error | Run `javaws ~/Downloads/<file>.jnlp` in a terminal and read the output. |
| Errors after a firmware update | Run the launcher *Java-Cache leeren*. |
| The console stays black | Allow port 5900 to the BMC. |
| Firefox ESR cannot connect | Use Firefox 3.6 or `ipmi-kvm`. |
| Firefox 3.6 shows empty buttons | Start it from the dock or with `firefox-3.6`, never from `/opt/firefox-3.6/firefox`. |

## License

Julian Siebert releases this repository under the
[Zero-Clause BSD license](LICENSE). Use it for any purpose, with or without
credit. The build downloads Debian packages, Eclipse Temurin (GPL-2.0 with
Classpath Exception), IcedTea-Web (GPL-2.0 with Classpath Exception), Firefox
3.6 (MPL 1.1, GPL 2.0, or LGPL 2.1), and Pango 1.42 (LGPL-2.0 or later). Each
keeps its own license. Supermicro, Firefox, and Java belong to their owners,
and this project has no affiliation with them.
