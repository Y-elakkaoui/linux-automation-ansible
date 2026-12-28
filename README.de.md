# Linux-Server automatisch einrichten mit Ansible

**Sprache:** [English](README.md) | Deutsch

[![Abnahmetest](https://github.com/Y-elakkaoui/linux-automation-ansible/actions/workflows/acceptance-test.yml/badge.svg)](https://github.com/Y-elakkaoui/linux-automation-ansible/actions/workflows/acceptance-test.yml)

Aus zwei frischen Debian-Servern werden mit **einem Befehl** zwei gleich eingerichtete, abgesicherte Intranet-Webserver. Ändert jemand etwas von Hand, stellt ein weiterer Lauf den Sollzustand wieder her. Ein automatisierter Abnahmetest mit 23 Prüfungen belegt beides.

> **Summary (EN):** Two fresh Debian servers become identically configured, hardened nginx intranet servers with one Ansible playbook. A second run changes nothing (idempotence), and a rerun repairs manual damage. 23 automated checks, run locally with Docker and on GitHub Actions. Documentation in German.

> **Hinweis:** Das Projekt wurde mit KI-Unterstützung (Claude) aufgebaut und getestet.

## Ausgangslage

Eine Firma richtet jeden Server von Hand ein. Das dauert, jeder Server sieht am Ende etwas anders aus, und niemand weiß genau, was eingestellt wurde. Mit Ansible steht der Sollzustand als Text in Git: nachvollziehbar, wiederholbar und prüfbar.

## Aufbau

```text
  control  (Ansible)  ── SSH mit Schlüssel ──>  web1  (Debian)
                      ── SSH mit Schlüssel ──>  web2  (Debian)
```

Alle drei laufen als Docker-Container. `web1` und `web2` haben zu Beginn nur SSH, sudo und Python.

## Was Ansible einrichtet

| Rolle | Ergebnis |
|---|---|
| [baseline](ansible/roles/baseline/tasks/main.yml) | Grundpakete, Konto `itadmin` mit SSH-Schlüssel, SSH abgesichert (kein root, kein Passwort, nur erlaubte Benutzer), Hinweistext |
| [webserver](ansible/roles/webserver/tasks/main.yml) | nginx mit Intranet-Seite, Versionsnummer versteckt, zwei Sicherheits-Header |

Welche Server dazugehören, steht in [inventory.yml](ansible/inventory.yml). Ein weiterer Server ist eine Zeile dort und ein Dienst in [docker-compose.yml](docker-compose.yml).

## Selbst ausprobieren

Benötigt: Docker und eine Bash (Linux, WSL oder Git Bash).

```bash
./lab.sh up     # drei Container starten
./lab.sh run    # Server einrichten
./lab.sh run    # noch einmal: changed=0
./lab.sh test   # Abnahmetest (baut das Lab neu auf)
./lab.sh down   # alles entfernen
```

## Abnahmetest

[tests/acceptance-test.sh](tests/acceptance-test.sh), Protokoll in [evidence/acceptance-test.txt](evidence/acceptance-test.txt).

| Bereich | Geprüft wird | Prüfungen |
|---|---|---|
| Einrichtung | Playbook läuft ohne Fehler | 1 |
| Idempotenz | Zweiter Lauf meldet `changed=0` | 2 |
| Webserver | Seite erreichbar, richtiger Name, keine Version, Sicherheits-Header | 10 |
| SSH | Schlüssel geht, root und Passwort werden abgelehnt | 6 |
| Selbstheilung | Seite gelöscht und nginx gestoppt, ein Lauf repariert nur den betroffenen Server | 4 |

## Was ich dabei gelernt habe

- **Zwischenspeicher:** Der erste Lauf fand das Paket `curl` nicht. `cache_valid_time` übersprang `apt update`, obwohl das frische Image noch keine Paketlisten hatte.
- **Tests müssen auch scheitern können:** Damals „bestanden“ 8 von 23 Prüfungen, obwohl gar nichts eingerichtet war, weil zum Beispiel „root wird abgelehnt“ auch auf einem kaputten Server stimmt. Jetzt prüft jeder Test auf die richtige Antwort, nicht nur auf das Ausbleiben einer falschen.

## Grenzen

- **Container statt VMs:** Ohne systemd lädt ein kleiner Handler SSH per Signal neu. Auf echten Servern nimmt man dafür das Modul `service`.
- **Keine Firewall** und keine automatischen Updates.
- **Nur HTTP:** Für ein echtes Intranet gehört TLS dazu.
- **Kontoschlüssel:** `itadmin` bekommt im Lab denselben Schlüssel wie Ansible. In einer Firma hat jede Person ihren eigenen.

## Nächste Schritte

1. Firewall-Rolle mit nftables auf echten VMs
2. TLS mit eigener Zertifizierungsstelle
3. Kennwörter und Schlüssel mit Ansible Vault verwalten
