# Flask deployment – Week 9 (Infrastructure & Cloud)

Automatische deployment van twee Flask-applicaties vanuit GitHub op een Linux-server in CML:
eerst met een Python **venv**, daarna met **Docker**.

| App | Functie | Poort server | Poort extern (Static PAT) |
|---|---|---|---|
| flask_app | datum/tijd, landkaart, weerbericht | 5050 | 192.168.80.70:8000 |
| flask_app_login | signup en login (SQLite, salted hash) | 5555 | 192.168.80.70:8555 |

## Netwerk (CML Free in VMware)
- router-1 E0/0 192.168.80.70/24 (outside, gw 192.168.80.2) – E0/1 10.123.0.1/24 (inside)
- ubuntu-te 10.123.0.254 | client-1 10.123.0.253 | server-1 10.123.0.252 | SW2 10.123.0.251
- Dynamic NAT (PAT overload) voor 10.123.0.0/24 → internettoegang voor de server
- Static PAT: 2224→22 (SSH), 8000→5050, 8555→5555

## Structuur
```
flask_app/              app 1 + requirements.txt + Dockerfile + .dockerignore
flask_app_login/        app 2 + requirements.txt + Dockerfile + .dockerignore
scripts/prep_venv.sh    server: DNS, software, folders, git clone/pull, venv + requirements, ufw
scripts/start_venv.sh   server: oude processen/containers stoppen, apps starten in venv
scripts/prep_docker.sh  server: DNS, folders, Docker installeren, opslag /data, service, git clone/pull
scripts/start_docker.sh server: images bouwen, oude containers vervangen, nieuwe starten
scripts/test_apps.sh    LABVM: interne + externe test, signup/login, rapport in tests/
scripts/show_users.py   toont de gebruikers in de SQLite-database
show_users.sh           LABVM: bash show_users.sh venv|docker|labvm
deploy_venv.sh          LABVM: volledige venv-deployment in één commando
deploy_docker.sh        LABVM: volledige Docker-deployment in één commando
```

## Werking van een deployment (vanaf de LABVM)
1. `git pull` op de LABVM: laatste versie van de scripts
2. `scp` van het prep-script naar de server, daarna uitvoeren via `ssh`
3. prep-script op de server: software + `git clone` (eerste keer) of `git pull` (daarna) + venv/Docker
4. apps starten (venv met nohup, of Docker-containers met port mapping)
5. `test_apps.sh`: intern, extern, signup en login – resultaat in `tests/test_<datum>.txt`

## Eenmalig (LABVM)
```
git clone https://github.com/AAS677/flask-deployment.git
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id -p 2224 cisco@192.168.80.70
ssh -t -p 2224 cisco@192.168.80.70 "echo 'cisco ALL=(ALL) NOPASSWD:ALL' | sudo tee /etc/sudoers.d/cisco"
```
SSH-sleutel en sudo zonder wachtwoord: nodig om zonder manuele tussenstappen te deployen (enkel in het lab).

## Deployment (LABVM)
```
cd ~/flask-deployment
bash deploy_venv.sh            # voormiddag
bash deploy_docker.sh          # namiddag
bash deploy_venv.sh --clean    # map op de server verwijderen en volledig opnieuw clonen
```

## Database (flask_app_login)
- venv op de server: `/data/db/login_venv.db`
- Docker: volume `/data/db/docker` op de server → `/db/login.db` in de container (blijft bewaard bij redeployment)
- Gebruikers tonen vanaf de LABVM: `bash show_users.sh venv` of `bash show_users.sh docker`

## Alles verwijderen en opnieuw deployen
`bash deploy_docker.sh --clean` verwijdert containers, images en de map op de server en bouwt alles opnieuw op.
Het deploy-script werkt ook alleen: als `~/flask-deployment` op de LABVM ontbreekt, clonet het de repo eerst.

## Testen
- Automatisch: `bash scripts/test_apps.sh` (zit ook in de deploy-scripts)
- Intern (client-1): `wget -qO- http://10.123.0.254:5050`
- Extern (Windows): http://192.168.80.70:8000 en http://192.168.80.70:8555
- Redeployment: wijzig "Versie" in `flask_app/templates/index.html` op GitHub → `bash deploy_docker.sh` → nieuwe versie zichtbaar.
