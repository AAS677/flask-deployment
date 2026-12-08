# flask_app - uitgebreid met datum/tijd, landkaart en weerbericht
# Gebaseerd op https://github.com/yroosel/flask-app (Lab 6.2.7)
from flask import Flask, render_template, request
from datetime import datetime
import pytz
TZ = pytz.timezone("Europe/Brussels")
import requests

microweb_app = Flask(__name__)

STAD = "Brussel"
LAT = 50.8467
LON = 4.3525

WEERCODES = {0: "Helder", 1: "Overwegend helder", 2: "Half bewolkt", 3: "Bewolkt",
             45: "Mist", 48: "Mist met rijp", 51: "Lichte motregen", 53: "Motregen",
             55: "Zware motregen", 61: "Lichte regen", 63: "Regen", 65: "Zware regen",
             71: "Lichte sneeuw", 73: "Sneeuw", 75: "Zware sneeuw", 80: "Regenbuien",
             81: "Regenbuien", 82: "Zware regenbuien", 95: "Onweer"}

def weerbericht():
    # Actueel weer via de gratis Open-Meteo API (geen API-key nodig)
    try:
        r = requests.get("https://api.open-meteo.com/v1/forecast",
                         params={"latitude": LAT, "longitude": LON,
                                 "current": "temperature_2m,wind_speed_10m,weather_code",
                                 "timezone": "Europe/Brussels"},
                         timeout=5)
        c = r.json()["current"]
        return {"temp": c["temperature_2m"], "wind": c["wind_speed_10m"],
                "omschrijving": WEERCODES.get(c["weather_code"], "Code " + str(c["weather_code"])),
                "tijd": c["time"]}
    except Exception as e:
        return {"fout": str(e)}

@microweb_app.route("/")
def main():
    nu = datetime.now(TZ).strftime("%d/%m/%Y %H:%M:%S")
    return render_template("index.html", nu=nu, weer=weerbericht(),
                           stad=STAD, lat=LAT, lon=LON)

if __name__ == "__main__":
    microweb_app.run(host="0.0.0.0", port=5050)
