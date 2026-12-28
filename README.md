# Automatic Linux server setup with Ansible

[![Acceptance test](https://github.com/Y-elakkaoui/linux-automation-ansible/actions/workflows/acceptance-test.yml/badge.svg)](https://github.com/Y-elakkaoui/linux-automation-ansible/actions/workflows/acceptance-test.yml)

**Language:** English | [Deutsch](README.de.md)

**One command** turns two fresh Debian servers into two identically configured, hardened intranet web servers. If someone changes something by hand, another run restores the intended state. An automated acceptance test with 23 checks proves both.

> **Note:** This project was built and tested with AI assistance (Claude).

## Starting point

A company sets up every server by hand. It takes time, every server ends up a bit different, and nobody knows exactly what was configured. With Ansible, the intended state is text in Git: traceable, repeatable and testable.

## Setup

```text
  control  (Ansible)  ── SSH with key ──>  web1  (Debian)
                      ── SSH with key ──>  web2  (Debian)
```

All three run as Docker containers. At the start, `web1` and `web2` only have SSH, sudo and Python.

## What Ansible sets up

| Role | Result |
|---|---|
| [baseline](ansible/roles/baseline/tasks/main.yml) | Base packages, account `itadmin` with SSH key, hardened SSH (no root, no passwords, only allowed users), login banner |
| [webserver](ansible/roles/webserver/tasks/main.yml) | nginx with an intranet page, hidden version number, two security headers |

The servers are listed in [inventory.yml](ansible/inventory.yml). Adding one means one line there and one service in [docker-compose.yml](docker-compose.yml).

## Try it

Needs Docker and a Bash shell (Linux, WSL or Git Bash).

```bash
./lab.sh up     # start three containers
./lab.sh run    # set up the servers
./lab.sh run    # again: changed=0
./lab.sh test   # acceptance test (rebuilds the lab)
./lab.sh down   # remove everything
```

## Acceptance test

[tests/acceptance-test.sh](tests/acceptance-test.sh), log in [evidence/acceptance-test.txt](evidence/acceptance-test.txt).

| Area | What is checked | Checks |
|---|---|---|
| Setup | Playbook runs without errors | 1 |
| Idempotence | Second run reports `changed=0` | 2 |
| Web server | Page reachable, right name, no version, security headers | 10 |
| SSH | Key works, root and passwords are refused | 6 |
| Self-repair | Page deleted and nginx stopped, one run repairs only the affected server | 4 |

## Lessons learned

- **Caching:** the first run could not find the `curl` package. `cache_valid_time` skipped `apt update` although the fresh image had no package lists yet.
- **Tests must be able to fail:** at that point 8 of 23 checks "passed" although nothing was set up, because for example "root is refused" is also true on a broken server. Now every test checks for the right answer, not only for the absence of a wrong one.

## Limits

- **Containers instead of VMs:** without systemd, a small handler reloads SSH by signal. On real servers, use the `service` module.
- **No firewall** and no automatic updates.
- **HTTP only:** a real intranet needs TLS.
- **Account key:** in the lab, `itadmin` gets the same key as Ansible. In a company, everyone has their own.

## Next steps

1. A firewall role with nftables on real VMs
2. TLS with an own certificate authority
3. Manage passwords and keys with Ansible Vault
