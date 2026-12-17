# Privacy Policy

Rustypaste on TerraMaster TOS 7 stores data only on the NAS. This package does not add telemetry, an account system, or a call home to Venel, TerraMaster, Docker Hub, or the upstream project. Package version 0.18.4 ships the upstream application image Rustypaste 0.18.2.

The same text is published, with usage instructions, at https://v3nel.github.io/tos-rustypaste/

## What is stored

All of it is under the application data root, `/Volume<N>/DockerAppData/rustypaste/` (`<N>` is the volume chosen at installation). The Compose file uses the `/Volume1/DockerAppData/rustypaste/` form from the Docker template. The platform maps that form onto the volume chosen at installation.

| Path | What it is | Who can read it |
|---|---|---|
| `config/config.toml` | Server settings, including the HTML landing page. No upload token. | Owner UID 1000, mode 644 |
| `config/auth_token` | The random upload and delete token created on first start | Owner UID 1000, mode 600 |
| `upload/` | Files and text visitors upload, plus the `oneshot`, `url`, `oneshot_url`, and `protected` directories the server creates | Owner UID 1000 |

The token is generated on the NAS from `/proc/sys/kernel/random/uuid`. It is not baked into the image or the Compose file, and the setup service does not print it.

Container logs stay with Docker (json-file driver, 10 MB per file, 3 files). They record upload requests. They do not contain the token.

## Retention period

Uploads, the configuration, and the token stay on the NAS local storage until you delete them. There is no default expiry.

To expire pastes, set `paste.default_expiry` in `config/config.toml` (for example `"7d"`) and restart Rustypaste. `delete_expired_files` is enabled and runs every hour (`interval = "1h"`), so a paste older than that expiry is removed on the hourly run.

Docker log files rotate at 10 MB, with 3 files kept.

Uninstall keeps `/Volume<N>/DockerAppData/rustypaste/` unless you choose to delete application data. The token and pastes also survive stop and start.

## User rights

You have full local control of this data on the NAS.

- Access: read `config/config.toml`, `config/auth_token`, and the files under `upload/`.
- Export and backup: copy `/Volume<N>/DockerAppData/rustypaste/` to another disk or share.
- Modification: edit `config.toml`, replace or remove uploads, and replace the token by deleting `config/auth_token` and starting the app again.
- Erasure: delete individual pastes or the whole data directory at any time. See Deletion channel.

No account with Venel, TerraMaster, or the upstream project is required to exercise these rights. The data is not held by those parties.

## Security measures

- Both containers run as non-root UID/GID 1000.
- Both containers set `cap_drop: ALL` and `no-new-privileges: true`.
- The upload token is generated locally on the NAS: 40 characters taken from `/proc/sys/kernel/random/uuid`. It is stored mode 600 in `config/auth_token`. It is not written to the image, the Compose file, or the container log.
- `expose_list = false`, so the file list is not public.
- `expose_version = false`, so the server version is not published.
- The service listens on HTTP port 18000. For use beyond the LAN, put an HTTPS reverse proxy in front of it. This package does not terminate TLS itself.

## Third-party sharing

There is none. The package sends zero telemetry, zero analytics, and zero data to a third party.

The containers do not phone home on start. Opening the landing page, downloading a paste, and uploading a file stay on the NAS. The landing page is static HTML with no scripts and no remote images, fonts, or requests.

The only outbound calls are ones you start yourself: a remote-file paste (`remote=<url>`) makes the server fetch the URL you named. This package does not issue that fetch at startup, and a normal file upload does not use it.

TOS App Center pulls `orhunp/rustypaste` and `busybox` from Docker Hub when it installs or recreates the containers. That pull is the platform fetching the images, not the running app sharing user data.

## Deletion channel

Delete one paste with the token (HTTP DELETE):

```bash
curl -H "Authorization: <token>" -X DELETE "http://<NAS-IP>:18000/<file-name>"
```

The same file, `config/auth_token`, is the upload token and the delete token. Or remove the file on disk, for example `/Volume<N>/DockerAppData/rustypaste/upload/<file-name>`.

Delete all Rustypaste data in either of these ways:

- Uninstall Rustypaste in the App Center and choose to remove application data.
- Stop the app and delete `/Volume<N>/DockerAppData/rustypaste/`.

Privacy questions and requests: https://github.com/v3nel/tos-rustypaste/issues

## Upstream

Rustypaste is MIT-licensed software by Orhun Parmaksız: https://github.com/orhun/rustypaste
