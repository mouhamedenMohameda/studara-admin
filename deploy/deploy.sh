#!/bin/bash
set -e

# Deploy Studara API (this repo) to the VPS behind api.radar-mr.com

SERVER_IP="5.189.153.144"
SSH_KEY="$HOME/.ssh/studara_deploy"
if [ ! -f "$SSH_KEY" ]; then
  SSH_KEY="$HOME/.ssh/tawjeeh_deploy"
fi
SSH_OPTS="-i $SSH_KEY -o StrictHostKeyChecking=no"

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "=== Deploying Studara API from $ROOT_DIR to $SERVER_IP ==="

# Build locally first
cd "$ROOT_DIR"
npm install
npm run build

# Create app directory on server
ssh $SSH_OPTS root@$SERVER_IP "mkdir -p /var/www/studara/api"

# Sync API files
rsync -avz -e "ssh $SSH_OPTS" \
  --exclude node_modules \
  --exclude .git \
  --exclude .env \
  --exclude .env.* \
  --exclude uploads \
  "$ROOT_DIR/" \
  root@$SERVER_IP:/var/www/studara/api/

# On server: install deps, run migrations, start API
ssh $SSH_OPTS root@$SERVER_IP << 'ENDSSH'
cd /var/www/studara/api
npm install --production

# Run DB migrations using DATABASE_URL from .env
DB_URL=$(grep DATABASE_URL .env | cut -d= -f2-)
for f in $(ls src/db/migrations/*.sql | sort); do
  echo "Running migration: $f"
  psql "$DB_URL" -f "$f" 2>/dev/null || true
done

# Start/reload the API (PM2 must already be installed on the VPS)
pm2 describe studara-api >/dev/null 2>&1 && pm2 reload studara-api --update-env || pm2 start dist/index.js --name studara-api
pm2 save
ENDSSH

echo "=== Deploy done! API should be live on https://api.radar-mr.com/api/v1 ==="

