# Free VM deployment

Prepared for one Oracle Always Free Ubuntu VM with Docker Engine and the Compose plugin.
Use only resources marked free and stay within the account's free limits. Free capacity is
not guaranteed; Oracle may reclaim idle instances. This is a small pilot deployment,
not a highly available service. Never scale the API to multiple replicas with this store.

## Account and server

1. Sign up/sign in at https://cloud.oracle.com/. Signup requires identity/card verification.
2. Create an Always Free eligible Ubuntu VM in the home region (for example an available
   A1 with 1 OCPU / 6 GB RAM and 50 GB boot disk). Verify the console's current free allowance
   and all resource estimates before creating it. Do not upgrade or select paid resources.
3. Keep the SSH private key on your computer. Allow SSH only from your IP. Allow TCP 80/443
   through the Oracle security list and host firewall. Do not expose port 4000.
4. Install Docker Engine and Compose using https://docs.docker.com/engine/install/ubuntu/.
5. Copy backend source to the VM, excluding .env, node_modules, data and uploads.
   A new cloud database starts empty; local demo credentials must not be deployed.
6. Point a hostname you control (a free DNS hostname is also usable) at the VM's public IP.

## Start

From backend/deploy on the server:

```sh
cp .env.example .env
chmod 600 .env
openssl rand -hex 48
openssl rand -hex 48
```

Edit .env: set API_HOST and put the two different generated secrets into JWT_ACCESS_SECRET
and JWT_REFRESH_SECRET. Keep secrets on the server, never in Git or chat. Set CORS_ORIGIN
to the actual web app origin (comma-separated if needed).

```sh
docker compose up -d --build
docker compose ps
docker compose logs --tail=100
```

Caddy obtains HTTPS certificates automatically once DNS and ports are reachable.
Verify https://YOUR_HOST/health and https://YOUR_HOST/docs/. Check registration, login,
photo upload, meal creation and survival after docker compose restart before distribution.
Database, photos and certificates live in persistent named volumes. Never use down -v.

## First admin

Register your own customer account through the app, then run offline on the server:

```sh
docker compose stop api
docker compose run --rm -e API_STOPPED=yes api node scripts/promote-admin.js YOUR_EMAIL
docker compose up -d api
```

Sign out and back in. Do not run the local demo seed on the cloud database.

## Connect the iPhone app

Rebuild from the repository root with the deployed address:

```sh
flutter build ios --release --dart-define=REBITE_API_URL=https://YOUR_HOST/api/v1
```

The installed app must be updated; its old LAN address will not automatically change.

## Backups and updates

Stop the API while taking matching backups of both database and uploads volumes, then
restart it. Store a copy outside the VM and test restoration. Volume names are shown by
docker volume ls (Compose adds the project prefix). Never copy just the SQLite main file
while the process is running, because recent changes may reside in its WAL file.

After copying updated source, run docker compose up -d --build. Named volumes are retained.
Disabled integrations (password recovery, social login and online payments) remain disabled.
