# Rustypaste for TOS 7 App Center

Packaging repository: **tos-rustypaste** — https://github.com/v3nel/tos-rustypaste

This tree builds two TerraMaster TOS 7 App Center Docker packages for [Rustypaste](https://github.com/orhun/rustypaste), a minimal, self-hosted file and text sharing service (pastebin). A plain HTTP POST, for example with `curl`, returns a short link. One archive per architecture, from the same sources: `x86_64` (AMD64) and `aarch64` (ARM64).

The packaging in this repository (Compose templates, language file, icon, build scripts and this README) is Copyright (c) 2026 Venel, under the MIT License in `LICENSE`. Rustypaste itself remains Copyright (c) 2021-2024 Orhun Parmaksız, MIT. This repository does not vendor the application. See `NOTICE`.

`publisher` in `config.ini` and `auth` in all 26 language sections are `Venel`. `help` stays the upstream issue tracker, https://github.com/orhun/rustypaste/issues. `official` stays https://github.com/orhun/rustypaste. No `TZ` value is set: the NAS decides the timezone (guide chapter 9, rule 7).

Pinned image, Docker Hub only: `orhunp/rustypaste:0.18.2`. The image is a bare `scratch` image (one static binary, no shell), runs as `1000:1000`, and has no healthcheck.

| TOS architecture | OCI manifest |
|---|---|
| `x86_64` (linux/amd64) | `sha256:695cd683d089268ba275a94df7297b0eb38d1cda2b012651308f863cb6639597` |
| `aarch64` (linux/arm64) | `sha256:26fd87f7b1531ee8f61940c41b3f05db500cf25f414d750e5ed310ad47bb04c2` |

Host port `18000`. **Rustypaste needs a `config.toml` before its first start**: without it the container exits with `config.toml is not found` and restarts in a loop. `scripts/prepare-config.sh` (run as root on the NAS) writes `config/config.toml` from `examples/config.toml` with a random upload token; uploads without the token are refused (HTTP 401). The container runs with `cap_drop: ALL` and `no-new-privileges`. Uploads are kept in `./upload`.

Build both archives and run the official self-test: `make`. Official self-test on 9 December 2026 (`TOSAppSelfTestingTool` 1.0.3), both archives and both source directories: **check passed, 1 warning** (`D16`: relative `./config` and `./upload` bind mounts, a supported form per guide 9.3).

| Archive | SHA-256 |
|---|---|
| `dist/rustypaste_x86_64.tar.gz` | `6115178723e7f44fca6e46881eee52dce276eb7e7ce4f3ef6515db53e13b9e1e` |
| `dist/rustypaste_aarch64.tar.gz` | `97a9002b706a3bf0dd4c8cbeb9295ada490ace2af143bc9d460543b07a5ee2d6` |

The same sums are in `SHA256SUMS`. The build is reproducible. Not verified on a real TOS NAS: see the test table below.

---

# Paquet TOS 7 App Center pour Rustypaste

Paquet Docker pour le centre d'applications TerraMaster TOS 7 : [Rustypaste](https://github.com/orhun/rustypaste) (MIT), service minimaliste et auto-hébergé de partage de fichiers et de texte (pastebin) : un simple HTTP POST, par exemple avec `curl`, renvoie un lien court. Deux archives, `x86_64` (AMD64) et `aarch64` (ARM64), à partir des mêmes sources.

Guide suivi : [terramaster-tos/tos-app-pkg-tools](https://github.com/terramaster-tos/tos-app-pkg-tools) **v2.7**, chapitres 8, 9, 15 et 16. Outil officiel : `TOSAppSelfTestingTool` **v1.0.3-beta**.

## Ce qui a été construit

Chaque archive contient exactement les quatre fichiers du chapitre 9.2 : `config.ini`, `rustypaste.lang` (26 langues), `rustypaste.svg` (icône originale, pas le logo amont) et `docker-compose.yml` (Compose 3.8, image épinglée par empreinte, utilisateur `1000:1000`, contrôle de santé).

| Chemin | Contenu |
|---|---|
| `package/templates/` | Modèles `config.ini` et `docker-compose.yml` |
| `package/common/` | Fichier de langue et icône |
| `package/x86_64/`, `package/aarch64/` | Arbres rendus |
| `image-lock.json` | Version et empreintes SHA-256 |
| `scripts/build.sh`, `Makefile` | Construction et contrôle |
| `dist/` | Archives, sommes SHA-256, rapports de l'outil officiel |
| `LICENSE` / `NOTICE` | MIT pour le packaging (Venel) ; Rustypaste reste MIT |

L'identifiant est `rustypaste`. Catégories : `Utilities`, `Web_Services`. Interface web minimale (page d'accueil texte) sur le port `18000` : `path` = `http://${ip}:18000`, `open_path` = `true`, `x-app-meta` présent. Le Compose n'a **pas de contrôle de santé** : l'image est vide (`scratch`), sans shell ni `wget`, et le binaire n'a pas de sous-commande de test.

## Version épinglée

Image `orhunp/rustypaste:0.18.2` (Docker Hub), index `sha256:764dc3ffdb5ead914400e02e4740be754951a9cf484a743ad6f32567e0f427f0`, résolue le 9 décembre 2026. Chaque paquet épingle le manifeste de son architecture (tableau ci-dessus), pas l'index. L'étiquette `latest` n'est pas utilisée. La configuration de l'image fixe déjà `User 1000:1000` ; le Compose le répète. Rustypaste quitte immédiatement si son fichier de configuration manque, d'où le répertoire `./config` monté et la variable `CONFIG=/app/config/config.toml`.

## Construire

```bash
make
```

Le script télécharge `TOSAppSelfTestingTool_amd64` v1.0.3-beta (SHA-256 vérifié), régénère les arbres, produit des archives reproductibles et relance l'outil officiel.

## Installation et utilisation

1. Installer et activer **DockerEngine**, puis installer l'archive qui correspond au processeur (`uname -m` : `x86_64` ou `aarch64`).
2. **Avant le premier démarrage**, créer `config/config.toml` dans le dossier de données de l'application (`/Volume<N>/DockerAppData/rustypaste/config/config.toml`). Le plus simple : `sudo sh scripts/prepare-config.sh /Volume1`, qui l'écrit à partir de `examples/config.toml` avec un jeton aléatoire de 40 caractères (mode 600, propriétaire 1000:1000). Le jeton n'est pas affiché : il est dans `auth_tokens`. Le script ne remplace jamais un fichier existant.
3. Démarrer l'application depuis le centre d'applications, puis ouvrir `http://<ip-du-nas>:18000`.
4. Envoyer un fichier : `curl -H 'Authorization: <jeton>' -F 'file=@exemple.txt' http://<ip-du-nas>:18000`. La réponse est le lien du fichier. Le téléchargement ne demande pas de jeton ; `expose_list` est désactivé, donc la liste des fichiers n'est pas publique.

Une application Docker n'est pas mise à jour par la plateforme (chapitre 9.6.2) : nouvelle version = désinstallation puis réinstallation. Les données sont conservées sauf si l'utilisateur coche la suppression.

## Données et droits

| Élément | Valeur |
|---|---|
| Utilisateur du conteneur | `1000:1000` |
| Capacités | `cap_drop: ALL`, `no-new-privileges` |
| Données | `./config` vers `/app/config` (`config.toml`, à créer) ; `./upload` vers `/app/upload` (fichiers déposés) |
| Réseau | port hôte `18000` vers le port conteneur `8000`, HTTP |
| Limites | 1 CPU, 256 Mo ; taille maximale d'un envoi : 100 Mo (réglable dans `config.toml`) |
| Contrôle de santé | aucun (image `scratch`) |
| Absents | `privileged`, `network_mode: host`, `docker.sock`, `cap_add`, fuseau `TZ` |

Un service de partage de fichiers peut être détourné. Les garde-fous retenus : jeton d'envoi obligatoire, liste des fichiers désactivée, types exécutables Windows et Java refusés (`mime_blacklist`), taille limitée. Ne pas exposer le port sur Internet sans reverse proxy HTTPS : le jeton circule en clair en HTTP. La revue TerraMaster pourrait aussi s'en méfier.

## Ce qui a été testé

| Test | Résultat |
|---|---|
| `TOSAppSelfTestingTool -c` sur les deux archives et les deux dossiers | **check passed**, 1 avertissement (`D16`, montages `./`) |
| `docker compose config` sur le Compose rendu | Valide (Compose v5.7.1 ; clé `version` signalée obsolète, conservée car le chapitre 9 exige un Compose 3.8) |
| `x86_64`, **sans** `config.toml` | Le conteneur redémarre en boucle, avec l'erreur `/app/config/config.toml is not found` dans les journaux |
| `x86_64`, avec le `config.toml` écrit par `prepare-config.sh` | Conteneur `running`, UID 1000, envoi sans jeton refusé (401), envoi avec jeton accepté, téléchargement identique, fichier créé en 1000:1000, page d'accueil 200 |
| `aarch64` (**émulation QEMU**), mêmes scénarios | Mêmes résultats |
| Installation réelle sur un NAS TOS 7 | **Non faite** : aucun NAS ni VM TOS disponible |

Avertissement `D16` de l'outil officiel : montages relatifs `./config` et `./upload`, forme que le guide (chapitre 9.3) cite comme prise en charge. Le test simule le `chown` que la plateforme fait sur les dossiers montés ; le comportement réel de TOS n'a pas été vérifié.

## Liste de contrôle avant soumission (chapitre 16)

| Contrôle | État |
|---|---|
| `config.ini` JSON valide, champs exigés présents, `low_version` = `7.0` | Fait |
| `open_path: true`, `path` en `http://${ip}:18000`, `x-app-meta` présent | Fait |
| Contrôle de santé | Absent, faute de shell dans l'image (voir plus haut) |
| `depend` contient `DockerEngine` ; `relation` contient `docker` et `DockerEngine` | Fait |
| 26 langues, `name`/`auth`/`descript` non vides, UTF-8 sans BOM, LF | Fait |
| Icône SVG nommée comme l'identifiant, moins de 50 balises | Fait |
| Image Docker Hub épinglée par empreinte, pas de `latest`, pas de `ghcr.io` | Fait |
| Pas de root, `privileged`, réseau host ni `docker.sock` ; aucun secret dans le Compose | Fait |
| Aucun port système réservé | Fait |
| Dépôt public avec une Release contenant les deux archives | À faire par le propriétaire |
| Identifiant `rustypaste` libre sur le portail développeur | À vérifier par le propriétaire |
| Essai sur un vrai TOS 7 (x86_64 et aarch64) | À faire |
