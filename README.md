# Homelab

This repo documents the homelab I run at home. The configs are the real ones I use, with passwords, addresses, and domain names swapped out for placeholders (see [Security of this repository](#security-of-this-repository)). This is a working example of how I've designed, set up, and secured my home network and homelab. I used this project not only to run media servers and other apps, but also to learn networking, security, and system administration in practice.

## Why this exists

I started off with a Western Digital My Book that held music, movies, and photos I'd collected over the years. I ran Plex for the movies, iTunes for the music, and the photos were an unorganized mess. I wanted something better, and honestly, I was tired of having 20 different subscriptions for services that I knew I could host myself.

I purchased a Synology NAS and a few mini PCs after watching some YouTube videos and reading some tutorials. When looking online for tutorials, I found [simplehomelab.com](https://www.simplehomelab.com/) and went down a rabbit hole of research, tinkering and breaking things. Soon my project became more than a home media server stack. It now runs apps for my media and photos, file sync and backups, ad blocking for the whole house, smart-home apps and security cameras, along with the security tools that protect all of it. The full list is in [Services](#services) below.

## Architecture

```mermaid
flowchart LR
    internet((Internet))
    cf[Cloudflare<br/>DNS + proxy]
    gw[UniFi Cloud Gateway Fiber<br/>zone-based firewall, VLANs]

    subgraph internal[Internal VLAN]
        pi[Raspberry Pi 4B<br/>AdGuard Home + Unbound]
        subgraph pve1[Proxmox VE: Geekom IT13]
            subgraph lxc[Docker LXC]
                traefik[Traefik]
                authelia[Authelia SSO]
                crowdsec[CrowdSec]
                apps[Plex, Immich, Nextcloud,<br/>Audiobookshelf, ...]
            end
        end
        nas[(Synology NAS<br/>backup target)]
    end

    subgraph mgmt[Management VLAN]
        subgraph pve2[Proxmox VE: Minisforum UN1245]
            haos[Home Assistant OS<br/>VM]
            frigate[Frigate NVR<br/>LXC]
        end
    end

    cams[Cameras<br/>UniFi Protect, Reolink]

    internet --> cf --> gw
    gw -->|HTTPS| traefik
    traefik --> crowdsec
    traefik --> authelia
    traefik --> apps
    pi -->|recursive DNS| internet
    pve1 -->|nightly rsync| nas
    cams -->|RTSP| frigate
    frigate --> haos
```

All clients on my home network use AdGuard Home on a Raspberry Pi for DNS. My UniFi setup allows me to assign this as the DNS server for all connected devices. When on LAN, I have DNS rewrites that resolve service hostnames directly to the Docker host using split DNS, so internal traffic never leaves the network. From outside, requests pass through Cloudflare and then a chain of Traefik middlewares (CrowdSec, geoblocking, rate limiting, security headers) before Authelia checks the session on the apps that use it. I remote into my home network with my gateway's built-in VPN (WiFiman Teleport): SSH, the Proxmox web UI and the gateway are never exposed to the internet.

## Hardware

| Device                    | Specs                                      | Role                                                                              |
| ------------------------- | ------------------------------------------ | --------------------------------------------------------------------------------- |
| Geekom IT13               | Intel Core i9-13900HK, 32 GB RAM, 2 TB SSD | Main Proxmox VE host. Runs the Docker LXC with the application stack.             |
| Minisforum UN1245         | Intel Core i5-12450H                       | Second Proxmox VE host. Home Assistant OS (VM) and Frigate NVR (LXC).             |
| Raspberry Pi 4B           | 8 GB RAM, Raspberry Pi OS Lite 64-bit      | Dedicated DNS server: AdGuard Home and Unbound.                                   |
| Synology NAS              | about 32 TB                                | Backup target for the SSD (one-way nightly mirror) as well as larger media files. |
| UniFi Cloud Gateway Fiber |                                            | Router, firewall, VLANs, DHCP, VPN.                                               |
| UniFi switches            | USW-Flex-2.5G-8-PoE, Flex Mini 2.5G        | Switching and PoE for cameras.                                                    |
| Cameras                   | UniFi G5 Instant, Reolink PoE doorbell     | Recorded by Frigate.                                                              |

## Services

Access tiers:

- **Public + SSO:** reachable from the internet, behind the full middleware chain and Authelia single sign-on (SSO).
- **Public + OIDC:** same middleware chain, but the app hands its login to Authelia through OpenID Connect instead of a login page in front, so its phone apps keep working. The app's own password login is turned off, so Authelia's 2FA still applies.
- **Public + app auth:** same middleware chain, but the app's own login instead of Authelia, because its desktop, phone or e-reader clients can't complete a login page in the middle.
- **Public, SSO to make changes:** anyone can look around, behind the same CrowdSec, country filter and rate limit. Adding or changing something goes through Authelia.
- **LAN only:** bound only to Traefik's internal entry point, so it is unreachable from the internet. I reach these over the VPN when I'm away.

| Service                                                                          | Purpose                                                          | Access                                          |
| -------------------------------------------------------------------------------- | ---------------------------------------------------------------- | ----------------------------------------------- |
| [Traefik](https://traefik.io/)                                                   | Reverse proxy, TLS (Let's Encrypt via Cloudflare DNS-01)         | Dashboard: LAN only                             |
| [Authelia](https://www.authelia.com/)                                            | Single sign-on and two-factor authentication                     | Login portal                                    |
| [CrowdSec](https://www.crowdsec.net/)                                            | Intrusion prevention; Traefik bouncer blocks known-bad IPs       | Internal                                        |
| [Docker Socket Proxy](https://github.com/Tecnativa/docker-socket-proxy)          | Filtered Docker API: one read-only proxy, one restart-only proxy | Internal                                        |
| [Gluetun](https://github.com/qdm12/gluetun)                                      | VPN egress gateway with a kill switch                            | Internal                                        |
| [Plex](https://www.plex.tv/)                                                     | Media server with Quick Sync transcoding                         | Public + SSO (web); apps use Plex remote access |
| [Immich](https://immich.app/) | Photo and video library with on-device ML (OpenVINO) | Public + OIDC |
| [Nextcloud](https://nextcloud.com/) | File sync, calendar, and contacts | Public + app auth (2FA) |
| [Audiobookshelf](https://www.audiobookshelf.org/) | Audiobooks and podcasts | Public + OIDC |
| [Calibre-Web Automated](https://github.com/crocodilestick/Calibre-Web-Automated) | E-book library with Kobo sync | Public + OIDC, password login still on (Kobo sync: device token) |
| [Mise](https://github.com/NicLedoux/mise) | Recipe sharing app that I built | Public, SSO to make changes |
| [Homepage](https://gethomepage.dev/)                                             | Dashboard with live status of every service                      | LAN only                                        |
| [Dozzle](https://dozzle.dev/)                                                    | Container log viewer                                             | LAN only                                        |
| [What's Up Docker](https://getwud.github.io/wud/)                                | Image update notifications                                       | LAN only                                        |
| [deunhealth](https://github.com/qdm12/deunhealth)                                | Restarts containers that fail their health check                 | Internal                                        |
| [Home Assistant](https://www.home-assistant.io/)                                 | Home automation (HAOS VM on the second node)                     | LAN and VPN only                                |
| [Frigate](https://frigate.video/)                                                | NVR with object detection on the Intel iGPU                      | LAN and VPN only                                |

The Docker host runs more services than are published here; this is just a representative selection.

## What's next

- More offsite backup. Photos and music already get a weekly encrypted copy in Backblaze B2, but everything else still lives only in the house.
- Nightly database backups. The weekly Proxmox backup includes the databases, but I'd like proper nightly dumps.
- Monitoring. Right now I find out something is down when someone in the house tells me. Automated alerts are in the future.
- A second DNS server. If the Raspberry Pi dies, the whole house loses the internet. I'm thinking a backup container running the same setup on the Minisforum.
- Pinned versions. A few apps still update to `latest` automatically; I've had a few automated updates break an app and needed troubleshooting.

## Repository layout

```
.
├── LICENSE
├── docs/
│   ├── network.md          VLANs, firewall policy, forced DNS, remote access
│   ├── dns.md              AdGuard Home and Unbound on the Raspberry Pi
│   ├── reverse-proxy.md    Traefik entry points, middleware chains, Authelia, CrowdSec
│   ├── storage-backup.md   SSD primary storage, NAS backup, versioned rsync
│   └── decisions.md        Design decisions and the reasons for them
├── dns-pi/                 Unbound config, AdGuard Home example config
├── docker-host/            Root Compose file, .env.example, per-service Compose files,
│                           Traefik dynamic configuration
├── frigate/                Frigate Compose file and .env.example
└── proxmox/                Backup script, LXC configuration example
```

## Credits and license

The Compose layout and the starting point for the Traefik setup came from [SimpleHomelab](https://www.simplehomelab.com/)'s [Docker-Traefik](https://github.com/SimpleHomelab/Docker-Traefik) project and Deployrr templates; the rest is my own work on top. This repo is under the [MIT license](LICENSE), which also includes SimpleHomelab's MIT notice for the parts based on their work.

## Security of this repository

This repository is public, so it contains no real secrets or identifying details:

- Credentials are Docker secrets (one file each in a `secrets/` folder) or `.env` values. Neither is committed; `.env.example` files show the variable names with placeholder values.
- `example.com` replaces the real domain. Network addresses use placeholder ranges (`10.20.x.0/24`). Host and user names are generic.
- The geoblock country list is replaced with `XX` placeholders.
- `.gitignore` excludes environment files, secrets, keys, certificates, application data and logs. Every file was scanned for secrets before the first commit.
