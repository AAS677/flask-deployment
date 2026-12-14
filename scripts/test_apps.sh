#!/bin/bash
# test_apps.sh - end-to-end test vanaf de LABVM: intern (op de server) en extern (Static PAT),
# inclusief signup en login. Gebruik: bash test_apps.sh venv|docker|all
# Rapport in ~/flask-deployment/tests/test_<datum>.txt
source "$HOME/flask-deployment/scripts/common.sh"
MODE=${1:-all}
mkdir -p "$LOCAL/tests"
LOG="$LOCAL/tests/test_$(date +%Y%m%d_%H%M%S)_$MODE.txt"
tekst() { grep -o '<b>[^<]*' | sed "s/<b>//;s/&#39;/'/g"; }

test_versie() {   # naam app_poort login_poort ext_app ext_login
    U="$1$(date +%H%M%S)"
    echo "== $1: intern (ubuntu-te) =="
    srv "curl -s -o /dev/null -w '   flask_app       localhost:$2  HTTP %{http_code}\n' http://localhost:$2;
         curl -s -o /dev/null -w '   flask_app_login localhost:$3  HTTP %{http_code}\n' http://localhost:$3"
    echo "== $1: extern (router-1, Static PAT) =="
    curl -s -o /dev/null -w "   flask_app       $EXT:$4  HTTP %{http_code}\n" http://$EXT:$4
    curl -s -o /dev/null -w "   flask_app_login $EXT:$5  HTTP %{http_code}\n" http://$EXT:$5
    echo "   pagina: $(curl -s http://$EXT:$4 | grep -o 'Versie [0-9]*')"
    echo "== $1: signup en login =="
    echo "   $(curl -s -d "username=$U&password=Test123" http://$EXT:$5/signup | tekst)"
    echo "   $(curl -s -d "username=$U&password=Test123" http://$EXT:$5/login  | tekst)"
    echo "   $(curl -s -d "username=$U&password=fout"    http://$EXT:$5/login  | tekst)"
}

{
echo "Testrapport $(date '+%d/%m/%Y %H:%M:%S') - $MODE"
[ "$MODE" != "venv" ]   && test_versie docker 5050 5555 8000 8555
[ "$MODE" != "docker" ] && test_versie venv   5051 5556 8001 8556
} | tee "$LOG"
echo "Testresultaat bewaard in $LOG"
