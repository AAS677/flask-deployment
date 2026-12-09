#!/bin/bash
# test_apps.sh - draait op de LABVM: end-to-end test van beide apps.
# Intern (op de server zelf) en extern (via Static PAT), inclusief signup en login.
# Resultaat wordt bewaard in tests/test_<datum>.txt
SERVER=cisco@192.168.80.70
PORT=2224
EXT=192.168.80.70
cd "$(dirname "$0")/.."
mkdir -p tests
LOG="tests/test_$(date +%Y%m%d_%H%M%S).txt"
U="test$(date +%H%M%S)"

{
echo "Testrapport $(date '+%d/%m/%Y %H:%M:%S') - methode: ${1:-?}"
echo "-- Intern (op ubuntu-te 10.123.0.254) --"
ssh -p $PORT $SERVER "curl -s -o /dev/null -w '   flask_app       localhost:5050  HTTP %{http_code}\n' http://localhost:5050;
                      curl -s -o /dev/null -w '   flask_app_login localhost:5555  HTTP %{http_code}\n' http://localhost:5555"
echo "-- Extern (via router-1, Static PAT) --"
curl -s -o /dev/null -w "   flask_app       $EXT:8000  HTTP %{http_code}\n" http://$EXT:8000
curl -s -o /dev/null -w "   flask_app_login $EXT:8555  HTTP %{http_code}\n" http://$EXT:8555
echo "   pagina: $(curl -s http://$EXT:8000 | grep -o 'Versie [0-9]*')"
echo "-- Signup en login (extern) --"
echo "   $(curl -s -d "username=$U&password=Test123" http://$EXT:8555/signup | grep -o '<b>[^<]*' | sed "s/<b>//;s/&#39;/'/g")"
echo "   $(curl -s -d "username=$U&password=Test123" http://$EXT:8555/login  | grep -o '<b>[^<]*' | sed "s/<b>//;s/&#39;/'/g")"
echo "   $(curl -s -d "username=$U&password=fout"    http://$EXT:8555/login  | grep -o '<b>[^<]*' | sed "s/<b>//;s/&#39;/'/g")"
} | tee "$LOG"
echo "Testresultaat bewaard in $LOG"
