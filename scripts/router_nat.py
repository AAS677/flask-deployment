# router_nat.py - controleert de Static PAT-regels op router-1 en voegt ontbrekende toe (netmiko)
from netmiko import ConnectHandler

SERVER = "10.123.0.254"
REGELS = {  # externe poort: interne poort op ubuntu-te
    2224: 22,     # SSH
    8000: 5050,   # flask_app        (Docker)
    8555: 5555,   # flask_app_login  (Docker)
    8001: 5051,   # flask_app        (venv)
    8556: 5556,   # flask_app_login  (venv)
}
router = dict(device_type="cisco_ios", host="192.168.80.70", username="cisco",
              password="cisco", secret="cisco", port=22, timeout=20)

with ConnectHandler(**router) as conn:
    conn.enable()
    run = conn.send_command("show running-config | include ip nat inside source static")
    ontbreekt = [f"ip nat inside source static tcp {SERVER} {intern} interface Ethernet0/0 {extern}"
                 for extern, intern in REGELS.items()
                 if f"Ethernet0/0 {extern}" not in run]
    if ontbreekt:
        conn.send_config_set(ontbreekt)
        conn.save_config()
        print(f"   router-1: {len(ontbreekt)} Static PAT-regel(s) toegevoegd en bewaard")
    else:
        print("   router-1: alle Static PAT-regels aanwezig")
    for extern, intern in REGELS.items():
        print(f"      192.168.80.70:{extern} -> {SERVER}:{intern}")
