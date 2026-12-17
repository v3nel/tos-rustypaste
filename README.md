# Rustypaste

Minimal file and text paste service for TerraMaster TOS 7 App Center. A plain HTTP POST, for example with curl, returns a short link. The application is [Rustypaste](https://github.com/orhun/rustypaste) 0.18.2 by Orhun Parmaksız. This repository is the TOS package, version **0.18.4**, publisher **Venel**.

One app id, `rustypaste`, and two archives: `x86_64` and `aarch64`.

## Features

- Landing page at `http://<NAS-IP>:18000/` (HTML, no scripts)
- Uploads require a random token created on the NAS at first start
- Downloads of a known link do not require the token
- The file list is not public
- Data stays on the NAS. See [PRIVACY.md](PRIVACY.md) and the public help page [https://v3nel.github.io/tos-rustypaste/](https://v3nel.github.io/tos-rustypaste/)

## Installation

1. TOS 7.0 or newer, with **DockerEngine** installed and enabled.
2. Install the archive that matches the CPU (`uname -m`: `x86_64` or `aarch64`) from the App Center.
3. Start Rustypaste. No manual config file is required before the first start.

The package does not set `TZ`. The container uses the NAS host timezone.

## Usage

1. Open `http://<NAS-IP>:18000/`. The page is static HTML and loads without contacting another host.
2. Read the upload token (below) and send a file:

```bash
curl -H "Authorization: <token>" -F "file=@example.txt" "http://<NAS-IP>:18000"
```

The reply is the file URL. `curl` that URL to download it. A request without the token is rejected (HTTP 401).

Delete that paste with the same token, or remove the file under `upload/`:

```bash
curl -H "Authorization: <token>" -X DELETE "http://<NAS-IP>:18000/<file-name>"
```

## Configuration

On first start, `rustypaste-setup` writes two files and then keeps running (it is not a one-shot init container):

| File | Role |
|---|---|
| `config/config.toml` | Server settings, from the Rustypaste v0.18.2 default, with the listen address `0.0.0.0:8000`, the upload directory `/app/upload`, and an HTML landing page. Mode 644. Not replaced if it already exists. |
| `config/auth_token` | One random token, 40 hex characters, mode 600. Used for upload and delete. Not replaced if it already exists. Not printed in the container log. |

`HOME` is `/app/upload` for both containers. Rustypaste is pointed at the config with `CONFIG=/app/config/config.toml`, `AUTH_TOKENS_FILE=/app/config/auth_token`, and `DELETE_TOKENS_FILE=/app/config/auth_token`. The same local file authorizes upload and delete.

The same text as the generated `config.toml` is in `examples/config.toml`. After the first start, edit the copy under the application data root. Restart the app to pick up changes. To issue a new token, stop the app, delete `config/auth_token`, and start again. Deleting `config.toml` regenerates the default file and drops your edits.

Read the token on the NAS:

```bash
sudo cat /Volume1/DockerAppData/rustypaste/config/auth_token
```

`/Volume1` is the path in the Compose template. If the app was installed on another volume, use that volume's `DockerAppData/rustypaste/config/auth_token`. `scripts/prepare-config.sh /VolumeN` prints the same paths and the token when the file is readable. It does not create or overwrite anything.

Largest upload is 10 MB (`max_content_length`), the upstream default. Windows executables, Java archives, and audio types are refused (`mime_blacklist`). Pastes do not expire unless you set `paste.default_expiry`.

## Ports

| Port | Protocol | Purpose |
|---|---|---|
| 18000 | TCP, HTTP | Host port published to container port 8000. Landing page, upload, and download. |

18000 is outside the TOS reserved set (22, 80, 443, 445, 3306, 5050, 5432, 6379, 8181, 8443). The setup service publishes no port.

## Volumes

Absolute bind mounts, the form in the Docker template (guide chapter 9). The platform places them under `/Volume<N>/DockerAppData/rustypaste/`. There is no relative `./` mount and no named volume.

| Host path in Compose | In the container | Contents |
|---|---|---|
| `/Volume1/DockerAppData/rustypaste/config` | `/app/config` | `config.toml`, `auth_token` |
| `/Volume1/DockerAppData/rustypaste/upload` | `/app/upload` | Uploaded files |

Both services run as `1000:1000`. The platform chowns these directories to that user before start (guide 9.6.1). Files the containers create are owned by UID 1000.

## Permissions

| Permission | Justification |
|---|---|
| Network: port 18000 | Web UI, upload, and download |
| File system: `/Volume<N>/DockerAppData/rustypaste/` | Configuration, token, and uploads |
| User: `rustypaste` (container UID 1000) | Both containers run as 1000:1000, with `cap_drop: ALL` and `no-new-privileges` |
| Shared folder: none | Docker apps do not use TNAS shared folders |

No root, no `--privileged`, no host network, no Docker socket.

## Runtime files

Paths are under the application data root `/Volume<N>/DockerAppData/rustypaste/`. The package does not write the NAS `/tmp`.

| Path | Purpose | Format | Created when | Growth | Lifecycle |
|---|---|---|---|---|---|
| `config/config.toml` | Server configuration | TOML | First start, if missing | Under 100 KB | Kept across restart and reinstall |
| `config/auth_token` | Upload token | One text line | First start, if missing | 41 bytes | Kept; mode 600 |
| `upload/` | Ordinary pastes | File bytes | On upload | Up to 10 MB each | Kept until you delete them |
| `upload/oneshot/`, `upload/url/`, `upload/oneshot_url/`, `upload/protected/` | Directories for those paste types | Directories | When the server starts | Empty until used | Kept |
| Container logs | Request log | Docker json-file | While running | 10 MB × 3 files | Docker rotates them. The token is not logged |

## Uninstall

Docker apps are not upgraded in place (guide 9.6.2). A newer package means uninstall, then install.

Uninstall with the default "keep data" (`clean=false`) leaves `/Volume<N>/DockerAppData/rustypaste/`, including the token and the uploads. That retention is standard TOS 7 behavior for Docker application data (guide 9.6.4): `compose down` does not delete bind mounts. Choose delete-data on uninstall (`clean=true`) to remove that directory. The package writes only those bind mounts. It does not add a named volume, an anonymous volume, or files outside `/Volume<N>/DockerAppData/rustypaste/`. The platform's cleanup matches paths under `/Volume*/DockerAppData/<app id>/`.

## Build

```bash
make
```

`scripts/build.sh` renders `package/x86_64` and `package/aarch64`, writes `dist/rustypaste_<arch>.tar.gz`, `SHA256SUMS`, and runs `TOSAppSelfTestingTool` v1.0.3. Each archive contains only `config.ini`, `rustypaste.lang`, `rustypaste.svg`, and `docker-compose.yml`.

`scripts/test-runtime.sh x86_64` and `scripts/test-runtime.sh aarch64` start the rendered Compose file from an empty data directory. aarch64 on an x86_64 host needs QEMU user emulation.

## Repository layout

```
README.md                 this file
PRIVACY.md                privacy policy (same text as the help page)
docs/index.html           public help and privacy page for GitHub Pages (`/docs`)
LICENSE                   MIT, packaging copyright Venel
NOTICE                    upstream copyright
image-lock.json           image tags and per-arch digests
examples/config.toml      the config the setup service writes
package/templates/        config.ini and Compose templates
package/common/           language file (26 languages) and icon
package/x86_64/           rendered x86_64 package
package/aarch64/          rendered aarch64 package
scripts/build.sh          render, pack, self-test
scripts/prepare-config.sh print the token path
scripts/test-runtime.sh   bring-up test
dist/                     archives, checksums, self-test reports
```

The submitted archive itself is only the four files in chapter 9.2. `config.ini` `icon` is `/images/icons/rustypaste.svg`; the platform maps that to the SVG at the archive root.

## Images

| Service | Image | Digest |
|---|---|---|
| `rustypaste` on x86_64 | `orhunp/rustypaste:0.18.2` | `sha256:695cd683d089268ba275a94df7297b0eb38d1cda2b012651308f863cb6639597` |
| `rustypaste` on aarch64 | `orhunp/rustypaste:0.18.2` | `sha256:26fd87f7b1531ee8f61940c41b3f05db500cf25f414d750e5ed310ad47bb04c2` |
| `rustypaste-setup` on x86_64 | `busybox:1.37.0` | `sha256:66a6306db78bf2dbf3487f293aa8d6990d8e506fdffab9cc43fe422becf886e4` |
| `rustypaste-setup` on aarch64 | `busybox:1.37.0` | `sha256:d82c2ab94640ded77cf76514ce6a84870761105058a4a9e51b05a8a79be97a6c` |

Docker Hub only. No `latest`. Each digest above is that architecture's image manifest from the multi-arch index, so the x86_64 package pulls `linux/amd64` and the aarch64 package pulls `linux/arm64`. The Rustypaste index is `sha256:764dc3ffdb5ead914400e02e4740be754951a9cf484a743ad6f32567e0f427f0`. The setup image is a Docker Official Image, used because the Rustypaste image has no shell with which to write a file. `rustypaste` waits until `rustypaste-setup` is healthy.

`rustypaste` has no healthcheck: the image is `scratch` and has no shell or HTTP client, and running the binary again would start a second server. `rustypaste-setup` is the healthchecked service.

## Support

- This package: [https://v3nel.github.io/tos-rustypaste/](https://v3nel.github.io/tos-rustypaste/) (the `help` URL in `config.ini`; source in [PRIVACY.md](PRIVACY.md) and `docs/index.html`)
- Upstream issues: https://github.com/orhun/rustypaste/issues
- Upstream project: https://github.com/orhun/rustypaste

## Changelog

### 0.18.4 (2026-12-17)

- `help` is `https://v3nel.github.io/tos-rustypaste/` (a rendered help and privacy page, `docs/index.html`)
- Privacy policy states retention, user rights, security measures, third-party sharing, and the deletion channel
- The same `config/auth_token` file authorizes HTTP DELETE
- Application images are unchanged: `orhunp/rustypaste:0.18.2` and `busybox:1.37.0`, still pinned per architecture

### 0.18.3 (2026-12-14)

- Setup service writes `config.toml` and a random upload token before Rustypaste starts, and stays running
- HTML landing page at `/`
- Absolute data paths under `/Volume1/DockerAppData/rustypaste/`
- `help` points at `PRIVACY.md`

### 0.18.2

- First TOS 7 package. Held because the container exited when `config.toml` was missing.

## License

Packaging (Compose, language file, icon, scripts, this README): MIT, Copyright (c) 2026 Venel, file `LICENSE`.

Rustypaste: MIT, Copyright (c) 2021-2024 Orhun Parmaksız. This repository does not vendor the binary. See `NOTICE`.
