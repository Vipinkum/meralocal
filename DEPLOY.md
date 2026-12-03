# Mera Local on Render (free) + Neon Postgres

1. Neon (neon.tech): create a project, copy the connection string (postgresql://...?sslmode=require).
2. GitHub: new repo with this folder's contents at the root (Dockerfile, start.sh, render.yaml, meralocal-api/).
3. Render: New > Blueprint > pick the repo. Fill in DB_URL, ADMIN_EMAIL, ADMIN_PASSWORD, APP_URL.
4. Open https://<name>.onrender.com/admin/login. API base for the app: https://<name>.onrender.com/api/v1

APP_KEY: if the app errors "Unsupported cipher", run `php artisan key:generate --show` anywhere and paste the value.
The free service sleeps after 15 min idle; the first request takes ~1 min. Demo OTP is 123456 (staging mode only).
