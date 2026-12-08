# flask_app_login - registratie (signup) en authenticatie (login)
# Gebaseerd op https://github.com/yroosel/PythonExperiments (flask_app_login.py, Lab 6.5.10)
# Wachtwoorden worden opgeslagen als salted hash (PBKDF2), queries met parameters (geen SQL-injectie)
from flask import Flask, request, render_template_string
from datetime import datetime
import pytz
TZ = pytz.timezone("Europe/Brussels")
import sqlite3, hashlib, os

microweb_app = Flask(__name__)
db_name = os.environ.get("DB_NAME", "login.db")

PAGINA = """
<html><head><title>Flask App Login</title>
<style>body {background: rgb(200, 220, 240); font-family: Arial;} form {margin-bottom: 20px;}</style>
</head><body>
<h1>Flask App Login</h1>
<p><b>{{ bericht }}</b></p>
<h2>Registreren (signup)</h2>
<form method="post" action="/signup">
  Gebruiker: <input name="username"> Wachtwoord: <input name="password" type="password">
  <input type="submit" value="Signup">
</form>
<h2>Inloggen (login)</h2>
<form method="post" action="/login">
  Gebruiker: <input name="username"> Wachtwoord: <input name="password" type="password">
  <input type="submit" value="Login">
</form>
</body></html>
"""

def db():
    conn = sqlite3.connect(db_name)
    conn.execute("""CREATE TABLE IF NOT EXISTS USERS (
        USERNAME TEXT PRIMARY KEY NOT NULL, SALT TEXT NOT NULL, HASH TEXT NOT NULL,
        ACCOUNT_CREATED TEXT, LAST_LOGIN TEXT, NUM_LOGINS INTEGER DEFAULT 0)""")
    return conn

def maak_hash(wachtwoord, salt):
    return hashlib.pbkdf2_hmac("sha256", wachtwoord.encode(), bytes.fromhex(salt), 100000).hex()

@microweb_app.route("/")
def home():
    return render_template_string(PAGINA, bericht="Welkom! Maak een account of log in.")

@microweb_app.route("/signup", methods=["POST"])
def signup():
    user, pw = request.form["username"], request.form["password"]
    if not user or not pw:
        return render_template_string(PAGINA, bericht="Vul gebruiker en wachtwoord in.")
    salt = os.urandom(16).hex()
    conn = db()
    try:
        conn.execute("INSERT INTO USERS (USERNAME, SALT, HASH, ACCOUNT_CREATED) VALUES (?, ?, ?, ?)",
                     (user, salt, maak_hash(pw, salt), datetime.now(TZ).strftime("%d/%m/%Y %H:%M:%S")))
        conn.commit()
        bericht = "Account '" + user + "' aangemaakt."
    except sqlite3.IntegrityError:
        bericht = "Gebruiker '" + user + "' bestaat al."
    conn.close()
    return render_template_string(PAGINA, bericht=bericht)

@microweb_app.route("/login", methods=["POST"])
def login():
    user, pw = request.form["username"], request.form["password"]
    conn = db()
    rij = conn.execute("SELECT SALT, HASH, NUM_LOGINS FROM USERS WHERE USERNAME = ?", (user,)).fetchone()
    if rij and maak_hash(pw, rij[0]) == rij[1]:
        nu = datetime.now(TZ).strftime("%d/%m/%Y %H:%M:%S")
        conn.execute("UPDATE USERS SET LAST_LOGIN = ?, NUM_LOGINS = ? WHERE USERNAME = ?", (nu, rij[2] + 1, user))
        conn.commit()
        bericht = "Login gelukt voor '" + user + "' (aantal logins: " + str(rij[2] + 1) + ")."
    else:
        bericht = "Login mislukt: foute gebruiker of wachtwoord."
    conn.close()
    return render_template_string(PAGINA, bericht=bericht)

if __name__ == "__main__":
    microweb_app.run(host="0.0.0.0", port=5555)
