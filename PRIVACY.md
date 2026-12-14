# Privacy

Rustypaste on TOS 7 stores data only on the NAS. This package does not add telemetry, an account system, or a call home to Venel, TerraMaster, Docker Hub, or the upstream project.

## What is stored

All of it is under the application data root, `/Volume<N>/DockerAppData/rustypaste/` (`<N>` is the volume chosen at installation; the Compose file uses the `/Volume1/DockerAppData/rustypaste/` form from the Docker template, which the platform maps onto that root).

| Path | What it is | Who can read it |
|---|---|---|
| `config/config.toml` | Server settings, including the HTML landing page. No upload token. | Owner UID 1000, mode 644 |
| `config/auth_token` | The random upload token created on first start | Owner UID 1000, mode 600 |
| `upload/` | Files and text visitors upload, plus the `oneshot`, `url`, `oneshot_url`, and `protected` directories the server creates | Owner UID 1000 |

The token is generated on the NAS from `/proc/sys/kernel/random/uuid`. It is not baked into the image or the Compose file, and the setup service does not print it.

Container logs stay with Docker (json-file, 10 MB, 3 files). They record upload requests. They do not contain the token.

## What leaves the NAS

Nothing does, unless a client explicitly asks for it.

- Opening `/`, downloading a paste, and uploading a file with `curl -F file=@...` stay on the NAS. The landing page is a static HTML document with no scripts and no remote images, fonts, or requests.
- The containers do not phone home on start and do not send usage statistics.
- Rustypaste can fetch a URL when a client uses its remote-file paste type and names that URL. That fetch is the request the client asked for. This package does not issue one at startup, and normal file upload does not use it.
- Image pulls from Docker Hub happen when the App Center installs or recreates the containers. That is the platform pulling `orhunp/rustypaste` and `busybox`, not the running app.

## Retention

Uninstall keeps this directory unless the user chooses to delete application data. The upload token and pastes survive stop and start. There is no default expiry; set `paste.default_expiry` in `config.toml` only if pastes should expire.

## Upstream

Rustypaste is MIT-licensed software by Orhun Parmaksız: https://github.com/orhun/rustypaste
