# arq-wine

[Arq 7](https://www.arqbackup.com/) for Windows, running under Wine in a
container on Linux, used from your web browser.

This is an unofficial hobby project. It is not affiliated with or supported by
Haystack Software, the makers of Arq. Arq is commercial software: you need your
own license or trial.

**Do not rely on it as your only backup.** The app starts, signs in and lists
cloud storage. A full backup and restore has not been verified; test your own
restores.

## Run

Needs an x86_64 Linux host with Docker or Podman, about 10 GB of disk and an
internet connection.

```sh
git clone https://github.com/mike503/arq-wine && cd arq-wine
cp .env.example .env            # set a password
mkdir -p data/config data/source data/storage data/restore
docker compose up -d            # or: podman-compose up -d
docker logs -f arq-wine         # or: podman logs -f arq-wine
```

The first start downloads Microsoft .NET 4.8 and Arq and installs them, which
takes about 10 minutes. The screen stays blank until it finishes. Later starts
take about a minute to show the window. By running it
you accept their license terms.

Then open <https://localhost:5800>, accept the self-signed certificate and log in.

## Options

Set these in `.env`. Compose passes them to the container.

| Variable | Default | What it does |
|---|---|---|
| `ARQ_WINE_WEB_USERNAME` | required | Web login |
| `ARQ_WINE_WEB_PASSWORD` | required | Web login |
| `ARQ_WINE_BIND` | `127.0.0.1` | Address to publish on |
| `ARQ_WINE_PORT` | `5800` | Port to publish on |
| `ARQ_WINE_UID`, `ARQ_WINE_GID` | `1000` | User the app runs as. Rootless Podman: `0` |
| `ARQ_WINE_CONFIG_DIR` | `./data/config` | Wine, Arq, its settings and keys |
| `ARQ_WINE_SOURCE_DIR` | `./data/source` | What to back up, read-only |
| `ARQ_WINE_STORAGE_DIR` | `./data/storage` | Local backup destination |
| `ARQ_WINE_RESTORE_DIR` | `./data/restore` | Where restores go |
| `ARQ_WINE_DISPLAY_WIDTH`, `ARQ_WINE_DISPLAY_HEIGHT` | `1280`, `800` | Screen size until a browser connects |
| `ARQ_WINE_IMAGE` | `ghcr.io/mike503/arq-wine:latest` | Image to run |

The base image has more settings (certificates, VNC, dark mode and others):
[jlesage/docker-baseimage-gui](https://github.com/jlesage/docker-baseimage-gui#environment-variables).

## In Arq

Wine shows the container's filesystem as drive `Z:`.

| In Arq | Host folder |
|---|---|
| `Z:\source` | `ARQ_WINE_SOURCE_DIR` |
| `Z:\storage` | `ARQ_WINE_STORAGE_DIR` |
| `Z:\restore` | `ARQ_WINE_RESTORE_DIR` |

## Limits

- No Windows snapshots (VSS): files that change during a backup may be captured
  mid-write.
- Linux ownership and permissions are not kept.
- The maximize button does not work. Drag the window's bottom-right corner, then
  close the window to save the size; it reopens by itself, and backups run in a
  separate service. A window larger than `ARQ_WINE_DISPLAY_WIDTH` x `ARQ_WINE_DISPLAY_HEIGHT`
  opens at the default size after a container restart.
- `podman restart` can fail with "Failed to bind port 5800". Use `stop`, then
  `start`.
- Arq's own updater is left as it is, and updating that way is untested.

## Security

The web page always uses HTTPS and a login, and listens on localhost unless you
change `ARQ_WINE_BIND`. Anyone who logs in can read `ARQ_WINE_SOURCE_DIR` and your stored
backups. Publish no other port from the container: the Arq agent listens inside
it. Keep it off the public internet, or put your own authentication proxy in
front.

`SOURCE_DIR` is mounted read-only, but with Podman, filesystems mounted below it
(a separate `/home` or data disk, `/run`) stay writable. Point it at the folder
you want backed up, not at `/`.

## Back up the settings

`ARQ_WINE_CONFIG_DIR` holds Arq's configuration and keys. Back it up, and keep your
backup encryption password somewhere else as well.

## How it works

- Base: [jlesage/baseimage-gui](https://github.com/jlesage/docker-baseimage-gui)
  (Debian), with WineHQ stable and Wine Gecko.
- On first start: .NET 4.8 through winetricks, then Arq's installer.
- `docker/hostfix.cs`: Arq's window sends `Host: localhost` without a port, which
  Wine's HTTP server never delivers. A small proxy adds the port.

Build it yourself:

```sh
docker build -t localhost/arq-wine docker/
echo ARQ_WINE_IMAGE=localhost/arq-wine >> .env
```

Every push to `main` publishes `ghcr.io/mike503/arq-wine:latest`. A `vX.Y.Z` tag
cuts a GitHub release and an image with that version.

Tested with Arq 7.54 and Wine 11.0. The approach follows
[backblaze-personal-wine-container](https://github.com/JonathanTreffler/backblaze-personal-wine-container).

MIT license, for the files in this repository.
