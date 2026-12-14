# show_users.py - toont de gebruikers in de SQLite-database van flask_app_login
# gebruik: python3 show_users.py <pad-naar-login.db>
import os, sqlite3, sys
pad = sys.argv[1] if len(sys.argv) > 1 else "login.db"
if not os.path.exists(pad):
    print("   nog geen database:", pad)
    sys.exit(0)
conn = sqlite3.connect(pad)
print("Database:", pad)
print(f"{'USERNAME':14} {'ACCOUNT_CREATED':20} {'LAST_LOGIN':20} {'LOGINS':>6}  HASH (begin)")
print("-" * 82)
for user, gemaakt, laatst, aantal, h in conn.execute(
        "SELECT USERNAME, ACCOUNT_CREATED, LAST_LOGIN, NUM_LOGINS, HASH FROM USERS ORDER BY rowid"):
    print(f"{user:14} {str(gemaakt):20} {str(laatst or '-'):20} {str(aantal):>6}  {h[:16]}...")
print("Aantal gebruikers:", conn.execute("SELECT COUNT(*) FROM USERS").fetchone()[0])
