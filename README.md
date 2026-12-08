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
flask_app/            app 1 + requirements.txt + Dockerfile + .dockerignore
flask_app_login/      app 2 + requirements.txt + Dockerfile + .dockerignore
scripts/prep_venv.sh    server: software, folders, venv, dependencies, ufw
scripts/start_venv.sh   server: oude processen stoppen, apps starten in venv
scripts/prep_docker.sh  server: folders, Docker installeren, service starten/controleren
scripts/start_docker.sh server: images bouwen, oude containers vervangen, nieuwe starten
deploy_venv.sh        LABVM: volledige venv-deployment in één commando
deploy_docker.sh      LABVM: volledige Docker-deployment in één commando
```

## Eenmalig (LABVM)
```
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id -p 2224 cisco@192.168.80.70
ssh -t -p 2224 cisco@192.168.80.70 "echo 'cisco ALL=(ALL) NOPASSWD:ALL' | sudo tee /etc/sudoers.d/cisco"
```
SSH-sleutel en sudo zonder wachtwoord: nodig om zonder manuele tussenstappen te deployen (enkel in het lab).

## Deployment (LABVM)
```
git clone https://github.com/AAS677/flask-deployment.git
cd flask-deployment
./deploy_venv.sh      # voormiddag
./deploy_docker.sh    # namiddag
```

## Testen
- Intern (client-1): `wget -qO- http://10.123.0.254:5050`
- Extern (Windows/LABVM): http://192.168.80.70:8000 en http://192.168.80.70:8555
- Redeployment: wijzig "Versie 1" in `flask_app/templates/index.html` op GitHub → `./deploy_docker.sh` → nieuwe versie zichtbaar.
