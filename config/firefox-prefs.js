// =============================================================================
//  Firefox-Voreinstellungen fuer alte IPMI-Weboberflaechen
//  Liegt im Container unter: /usr/lib/firefox-esr/defaults/pref/ipmi-legacy.js
//  Pruefen in Firefox: about:config
// =============================================================================

// TLS 1.0 / 1.1 wieder erlauben (1 = TLS 1.0, 4 = TLS 1.3)
pref("security.tls.version.min", 1);
pref("security.tls.version.enable-deprecated", true);
pref("security.tls.version.fallback-limit", 1);

// Alte Cipher, die IPMI-Firmware von ~2014 oft noch braucht
pref("security.ssl3.rsa_des_ede3_sha", true);
pref("security.ssl3.rsa_aes_128_sha", true);
pref("security.ssl3.rsa_aes_256_sha", true);

// Kein "Unsichere Verbindung"-Zwang zu https, keine Downgrade-Bremse
pref("security.tls.hello_downgrade_check", false);
pref("security.ssl.require_safe_negotiation", false);
pref("security.ssl.treat_unsafe_negotiation_as_broken", false);

// Startseite leer, kein Ballast beim ersten Start
pref("browser.startup.homepage", "about:blank");
pref("browser.aboutwelcome.enabled", false);
pref("datareporting.policy.dataSubmissionEnabled", false);

// Downloads ohne Nachfrage nach ~/Downloads (= Ordner ./downloads auf dem Host)
pref("browser.download.useDownloadDir", true);
pref("browser.download.folderList", 2);
pref("browser.download.dir", "/home/ipmi/Downloads");
