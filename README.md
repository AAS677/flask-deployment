# Flask deployment – Week 9 (Infrastructure & Cloud)

Automatische deployment van twee Flask-applicaties vanuit GitHub op een Linux-server (ubuntu-te) in CML,
met een Python **venv** én met **Docker**, tegelijk op dezelfde server. Alles wordt gestart vanaf de LABVM.

| Versie | App | Poort server | Extern (Static PAT) | Start als |
|---|---|---|---|---|
| Docker | flask_app | 5050 | 192.168.80.70:8000 | container (`--restart unless-stopped`) |
| Docker | flask_app_login | 5555 | 192.168.80.70:8555 | container + volume `/data/db/docker` |
| venv | flask_app | 5051 | 192.168.80.70:8001 | systemd-service `venv-flask-app` |
| venv | flask_app_login | 5556 | 192.168.80.70:8556 | systemd-service `venv-flask-login` |

Containers en services starten automatisch opnieuw na een herstart van de server.

## Netwerk (CML Free in VMware) – lab: `cml_lab_week9.yaml`
- router-1 E0/0 192.168.80.70/24 (outside, gw 192.168.80.2) – E0/1 10.123.0.1/24 (inside)
- ubuntu-te 10.123.0.254 | client-1 10.123.0.253 | server-1 10.123.0.252 | SW2 10.123.0.251
- PAT overload voor 10.123.0.0/24 (internet voor de server)
- Static PAT: 2224→22, 8000→5050, 8555→5555, 8001→5051, 8556→5556 (gecontroleerd door `scripts/router_nat.py`)

## Eén commando
```
bash deploy_all.sh            # alles opbouwen of herstellen na een reset
bash deploy_all.sh --clean    # alles op de server verwijderen en volledig opnieuw opbouwen
```
`deploy_all.sh` werkt ook als enkel dat bestand overblijft: het clonet de repo eerst opnieuw.

Stappen:
0. LABVM: `git clone` of `git pull`
1. wachten tot de server bereikbaar is; SSH-sleutel en sudo zonder wachtwoord (automatisch opnieuw na een reset)
2. backup van beide databases naar de LABVM (`~/flask-backup`)
3. router-1: ontbrekende Static PAT-regels toevoegen (netmiko)
4. `prep_docker.sh` op de server: DNS, Docker, service, `git clone/pull`
5. `prep_venv.sh` op de server: software, venv + requirements, firewall (ufw)
6. databases terugzetten uit de backup als ze weg zijn (na een reset)
7. Docker-containers en venv-services starten
8. end-to-end test (intern, extern, signup, login) – rapport in `tests/`
9. gebruikers in beide databases tonen
10. automatische backup elke minuut (crontab op de LABVM)

Apart: `bash deploy_venv.sh` en `bash deploy_docker.sh` (ook met `--clean`).

## Databases (flask_app_login)
- venv: `/data/db/login_venv.db` – Docker: `/data/db/docker/login.db` (volume `/db` in de container)
- Wachtwoorden worden nooit opgeslagen: per gebruiker een salt + PBKDF2-SHA256-hash
```
bash show_users.sh venv       # gebruikers van de venv-versie
bash show_users.sh docker     # gebruikers van de Docker-versie
bash show_users.sh open       # beide databases openen in DB Browser for SQLite
bash backup_db.sh             # backup naar ~/flask-backup
bash backup_db.sh restore     # ontbrekende databases terugzetten
```

## Structuur
```
deploy_all.sh  deploy_venv.sh  deploy_docker.sh  backup_db.sh  show_users.sh   (LABVM)
scripts/common.sh        gedeelde instellingen en functies (LABVM)
scripts/router_nat.py    Static PAT controleren op router-1 (netmiko)
scripts/test_apps.sh     end-to-end test (LABVM)
scripts/show_users.py    gebruikers uit een SQLite-database tonen
scripts/prep_venv.sh     server: DNS, software, git clone/pull, venv, ufw
scripts/prep_docker.sh   server: DNS, Docker, opslag /data, service, git clone/pull
scripts/start_venv.sh    server: venv-apps als systemd-service (5051, 5556)
scripts/start_docker.sh  server: images bouwen, containers vervangen (5050, 5555)
flask_app/ flask_app_login/   apps + requirements.txt + Dockerfile + .dockerignore
cml_lab_week9.yaml       CML-lab (router met NAT)
```

## Eenmalig op de LABVM (aanbevolen)
```
sudo apt install -y sshpass     # SSH-sleutel na een reset zonder wachtwoord te typen
```
