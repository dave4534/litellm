# Dave's AI Gateway

LiteLLM proxy and admin UI, run as a container on Vercel with a Neon Postgres database.

## First-time setup

    ./setup.sh

It adds the database, sets the secrets and deploys. Secrets live only in Vercel, never in this repo.

## Upgrading LiteLLM

Change the image in `Dockerfile.vercel`, run `./migrate.sh`, then push.
The first setup also needs `./migrate.sh` once, since the app does not update the database on startup.

## Why there is a cron job

The app shuts down after about 5 minutes without traffic, and a cold start takes 20 to 50 seconds. `vercel.json` pings `/health/liveliness` every 4 minutes to keep it warm. This needs a Pro plan.
