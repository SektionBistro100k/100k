# Telegram League (steg 0 och 1)

Kräver Node 22. Lokal Supabase kräver även Docker.

    npm install
    npm test                  # databastester (PGlite, ingen Docker behövs)
    npm run dev               # http://localhost:3000
    cp .env.example .env      # fylls i från steg 2
    npx supabase init         # första gången
    npx supabase start
    npx supabase db reset     # kör migrationerna

## Beslut
- Bara gruppen ser sidan, med gemensamt lösenord.
- Ett album räknas som en bild.
- Bilder skickade som fil räknas.
- Historiken importeras med skript och syns i admin.
- Gruppen är en vanlig chattgrupp (9 personer) och behöver inte uppgraderas.
