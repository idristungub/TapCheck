# Putting it on a server

GitHub Actions starts both programs with these files on every push, then sends a sensor reading through them. It has not been run on a public server.

You need a Linux server with Docker, and a web server such as Caddy or Nginx in front to provide HTTPS. The app expects HTTPS, so logging in won't work without it.

1. Copy the project to the server and create a file called `.env` next to `compose.yml`:

   ```
   SECRET_KEY_BASE=
   API_TOKEN=
   SENSOR_SECRET=
   USER_NAME=
   USER_PASSWORD=
   ```

   Use a different long random value for each of the first three. `openssl rand -hex 32` makes one. The last two create the first user.

2. Start it:

   ```
   docker compose up --build --detach --wait
   ```

3. Point HTTPS at port 3000 for the app and port 4000 for the gateway. Both ports are only open to the server itself.
4. Remove `USER_PASSWORD` from `.env` once you have logged in.

**To add another user:**

```
docker compose exec -e USER_NAME=name -e USER_PASSWORD=password app bin/rails db:seed
```

**To update:** copy the new files and run step 2 again. Database changes happen when the app starts. The gateway keeps sensor readings while the app restarts.

**To back up:** the database is in the `app-data` volume. Copy it with SQLite's own command, because copying a file that is in use can go wrong:

```
docker compose exec app sqlite3 storage/production.sqlite3 ".backup storage/backup.sqlite3"
docker compose cp app:/rails/storage/backup.sqlite3 .
```

## If something goes wrong

| What you see | Look at |
| --- | --- |
| Logging in returns to the login page | The address must start with `https://` |
| Pages don't update by themselves | The web server in front must allow WebSockets on `/cable` |
| `answered 401` in the gateway's log | `API_TOKEN` is different in the two programs |
| Sensor messages get `Wrong signature` | `SENSOR_SECRET` doesn't match the sensor company's |
| A sensor's readings never appear | The gateway's `/data/rejected` folder, and the sensor code on the tap |

`docker compose logs` shows the logs of both programs.
