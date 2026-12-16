# SARG distribution layout

SARG distribution is intentionally independent from Telegram Desktop's official download and update infrastructure. Do not point SARG builds at `desktop.telegram.org`, `td.telegram.org`, Telegram's update channels, or Telegram's release assets.

## Separate services and paths

Use separate hostnames (recommended) or separate URL roots:

| Purpose | Suggested host | Server directory | Public path |
|---|---|---|---|
| Public installers / portable builds | `download.YOUR_DOMAIN` | `/srv/sarg/downloads` | `/` |
| Signed in-app update feed and manifests | `updates.YOUR_DOMAIN` | `/srv/sarg/updates` | `/current`, `/current2`, `/manifests/` |
| Economy / account API | `api.YOUR_DOMAIN` | systemd API service | `/v1/` |

Replace `YOUR_DOMAIN` with a domain controlled by the SARG project. These are deployment placeholders, not live service addresses.

## Release artifact convention

Keep desktop downloads separate from updater metadata. Publish immutable, versioned artifacts by platform and architecture, for example:

- `SARG-Desktop-<version>-linux-x64.tar.xz`
- `SARG-Desktop-<version>-windows-x64.zip`
- `SARG-Desktop-<version>-macos-arm64.dmg`

Publish SHA-256 checksums alongside each public installer. Do not use a mutable `latest` filename as the only source of truth.

## In-app updater security gate

The desktop updater in the inherited Telegram codebase supports signed update manifests and pinned root public keys. A separate SARG updater must use a SARG-owned root key and SARG-owned signing keys. Do not reuse Telegram's private signing keys, Telegram's feed, or the inherited Telegram public root key as SARG's trust identity.

Before enabling SARG in-app updates:
1. Generate a new SARG Ed25519 root key offline on a trusted machine.
2. Keep the root private key offline; publish only its public key in the application source.
3. Generate an online release-signing key and keep it in a protected signing service or offline release workflow.
4. Create and sign the SARG manifest and update packages according to the existing `core/update_verify` format.
5. Wire the SARG build to the SARG update feed only and disable Telegram MTP/channel fallback for SARG builds.
6. Test signature rejection, rollback prevention, interrupted downloads, bad hashes, and upgrade from the previous SARG release.

**Do not enable auto-update until the SARG root key and release-signing workflow exist.** The current repository's embedded update trust data is inherited from upstream; changing the URL alone would not create an independent, secure update system.

## Server directories

On the VPS:

```bash
sudo install -d -m 0755 /srv/sarg/downloads /srv/sarg/updates/manifests /srv/sarg/updates/packages
sudo chown -R root:root /srv/sarg/downloads /srv/sarg/updates
```

Release automation should upload artifacts to the matching directory atomically, verify checksums, and publish the signed manifest last. Never allow the web server process to write or replace published release files.

See [the Nginx example](../deploy/iran/nginx-sarg.conf.example). It is a routing template only; configure real DNS, TLS certificates, and firewall rules before use.
