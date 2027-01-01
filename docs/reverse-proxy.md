# Reverse proxy

I needed to have some apps in my Docker stack facing the internet so I could access them from outside my home network. Apps for media like photos and audiobooks are helpful to access when away. Other apps, that monitor and control my stack, are purely administrative and don't need to be accessed from an external website (and in an emergency, I can always VPN into my home network to use them).

Traefik helps me with this setup. Every web app on the server sits behind it, and it handles the HTTPS certificates, the login and the blocking. Authelia provides the login page, and CrowdSec keeps and blocks a list of known attackers.

## What a request goes through

Before a request even reaches my house, Cloudflare blocks visitors from other countries and known bots. My router only accepts web traffic that comes from Cloudflare, so nobody can skip that step.

After that, every public app gets the same checks in Traefik, in the same order:

1. CrowdSec blocks addresses known for attacks, scanning or spam.
2. A second country filter, as a backup to Cloudflare's, blocks traffic from outside the countries I live in and/or visit.
3. A rate limit slows down anyone sending a flood of requests. Password guessing is handled separately: Authelia locks out an account after repeated failed logins.
4. Security headers tell browsers to only use HTTPS and to block some common tricks.
5. Authelia asks for a username, password and a second factor. User groups break up permissions on each user, and only the admins group can open the admin tools.

Several apps skip the Authelia step in front of them, because their phone, tablet or e-reader apps can't handle a login page in the middle. Immich and Audiobookshelf hand their login to Authelia instead, using OpenID Connect, with their own password login turned off, so they still need Authelia's two-factor. Nextcloud uses its own login, which also requires two-factor. Calibre-Web also offers a login through Authelia, but its own password login can't be turned off, and Kobo e-readers sync books using a private token in the address. All of them still go through CrowdSec, the country filter and the security headers, and all but the Kobo sync path go through the rate limit.

## An app I wrote myself

[Mise](https://github.com/NicLedoux/mise) is a recipe app I built, first for a class and then again properly. I run a copy at home for family and friends.

I didn't want people to log in just to look up a recipe, but I also didn't want them to need another password to add one. So Traefik only puts Authelia in front of one address: the login link. Everything else is open to look at, but still goes through CrowdSec, the country filter and the rate limit. When someone taps "Log in", they go to Authelia and come straight back to the page they were on, already signed in.

The part to get right was trust. Authelia passes the username along in a header, and anyone can type a header. So Traefik also adds a secret key to that one address, and Mise ignores the username unless the key is right. In testing, every attempt to sign in as someone else without the key was refused.

## Keeping the admin tools inside

The dashboard, the log viewer and the update checker are only reachable from the home network. While working on this repo I found a gap: those apps were also open directly on the server's address, so anyone on the home network could open the log viewer without logging in. That has been fixed and now they only listen where Traefik can reach them. When I'm away, I connect over the VPN to access them.

## Limiting what apps can do to the server

Several of these tools need to read information from Docker, like which apps are running. Giving an app direct access to Docker is the same as giving it full control of the server. So they go through a small gatekeeper instead. One gatekeeper only allows reading. A second one only allows restarting an app, which a helper uses to restart apps that stop responding. If one of the dashboards were ever hacked, it couldn't use Docker to take over the server.

## A few smaller details

- The server uses one certificate for every app name, so the names of my apps never show up in the public certificate logs.
- Because requests come through Cloudflare, Traefik would normally see Cloudflare's address instead of the visitor's. Cloudflare passes along the real address, and Traefik only accepts that from Cloudflare and my own network, so nobody on the internet can fake it to dodge a ban or the rate limit.
- CrowdSec also feeds a firewall bouncer on the Proxmox host, so a banned address is dropped by the host's firewall too, not only by Traefik.
