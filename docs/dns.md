# DNS and ad blocking

I've been tired of being marketed to my entire life. From signing up for the Do Not Call list to sending junk mail back marked Return to Sender, I've just never been a fan of traditional marketing tactics. The internet has only gotten worse, with ads everywhere, some containing trackers or malicious code. I started early using uBlock Origin and alternative DNS servers for my personal laptop and phone. After following some tutorials and tinkering with a Raspberry Pi, along with several iterations of Pi-hole, I finally settled on AdGuard Home with Unbound on my Raspberry Pi.

## How it works here

My Raspberry Pi runs Raspberry Pi OS Lite and two programs. AdGuard Home works like Pi-hole: it answers every device in the house, blocks ads, trackers and known malicious sites, and keeps a log so I can see what's being blocked. The other app, Unbound, does the actual lookups. Instead of asking Google or my provider, it goes straight to the servers that run the internet's naming system, so no single company sees my browsing history.

I left out any backup lookup service on purpose. If Unbound stops working, lookups fail instead of quietly falling back to Google. I'd rather know it's broken so I can troubleshoot and fix.

Unbound also checks the digital signatures that some domains publish, so it can tell if an answer has been tampered with on the way.

My UniFi gateway lists the Pi's IP address as the DNS server, and several firewall rules block other devices from going around it.

## Why it has its own Raspberry Pi

AdGuard Home first ran on the main server in its own LXC. But every time I restarted that server for updates or maintenance, the whole house lost the internet until it came back up. Moving it to a Raspberry Pi that does nothing else fixed that. It's still one device, so if the Pi dies, DNS goes with it. A second DNS server is on my to-do list.

## Same names at home and away

I've also written custom DNS rewrites that let me use a web address to go straight to a local app. For example, a name like `photos.example.com` points straight at the server in the next room instead of going out to Cloudflare and back. The same names and the same security certificates work whether I'm home or away, and this helps me to not need to remember 40 different IP addresses with ports.

The config files are in [`dns-pi/`](../dns-pi/). The AdGuard Home file is a shortened example, because the real one holds the admin password.
