// =============================================================================
//  Voreinstellungen fuer den ALTEN Firefox 3.6 (2010)
//  Liegt im Container im Profil des alten Firefox: ~/.firefox-3.6/user.js
//  Pruefen in Firefox 3.6: about:config
//
//  Warum user.js und nicht defaults/pref/? Firefox 3.6 liest seine eigene
//  firefox.js zuletzt und wuerde dort stehende Werte (Startseite, Updates, ...)
//  wieder ueberschreiben. user.js gewinnt immer und wird bei JEDEM Start neu
//  angewendet - Aenderungen in about:config halten also nur bis zum Neustart.
//
//  Firefox 3.6 ist ein Allrounder fuer alte Weboberflaechen (IPMI, Switches,
//  Router, USV, Drucker ...). Er darf ueberall hin, auch ins Internet.
//  Er hat aber seit 2012 keine Sicherheitsupdates mehr.
// =============================================================================

// --- Version 3.6 behalten: keine Updates, keine Sperrlisten -------------------
// (Mozillas Update- und Sperrlisten-Dienste fuer 3.6 gibt es ohnehin nicht mehr.)
user_pref("app.update.enabled", false);
user_pref("app.update.auto", false);
user_pref("extensions.update.enabled", false);
user_pref("extensions.blocklist.enabled", false);
user_pref("browser.search.update", false);
user_pref("browser.safebrowsing.enabled", false);
user_pref("browser.safebrowsing.malware.enabled", false);
user_pref("geo.enabled", false);

// --- ruhiger Start ------------------------------------------------------------
user_pref("browser.startup.homepage", "about:blank");
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("startup.homepage_welcome_url", "");
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("browser.rights.3.shown", true);
user_pref("browser.rights.override", true);     // Leiste "Lernen Sie Ihre Rechte kennen" aus
user_pref("browser.sessionstore.resume_from_crash", false);
// Firefox 3.6 fragt sonst NetworkManager und geht ggf. in den Offline-Modus
user_pref("toolkit.networkmanager.disable", true);
user_pref("network.manage-offline-status", false);

// --- alte TLS-Versionen (Standard bei 3.6, hier nur zur Dokumentation) --------
// Firefox 3.6 kann SSLv3 und TLS 1.0 - genau das, was IPMIs von 2010 sprechen.
user_pref("security.enable_ssl3", true);
user_pref("security.enable_tls", true);

// --- Downloads ohne Nachfrage nach ~/Downloads (= Ordner ./downloads) ---------
// .jnlp-Dateien oeffnet er direkt mit javaws (siehe firefox-3.6-mimeTypes.rdf).
user_pref("browser.download.useDownloadDir", true);
user_pref("browser.download.folderList", 2);
user_pref("browser.download.dir", "/home/ipmi/Downloads");

// --- Cache ausserhalb des Profils --------------------------------------------
// Das Profil liegt im dauerhaften Volume; der Cache soll es nicht aufblaehen.
user_pref("browser.cache.disk.parent_directory", "/home/ipmi/.cache/firefox-3.6");
