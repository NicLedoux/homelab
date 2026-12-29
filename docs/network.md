# Network

My house is full of devices I don't fully trust: smart-home gadgets, a video doorbell, TVs that phone home. If one of them gets hacked, I don't want someone to be able to see my laptop or the server with my photos on it. So the network is split into separate VLANs, and the firewall decides what each one is allowed to talk to.

Everything runs on UniFi equipment: a Cloud Gateway Fiber as the router and firewall, and UniFi switches.

## Splitting the network

I split my network into three different VLANs. The default one holds the servers, the Raspberry Pi, the NAS, and general Wi-Fi for phones and laptops. A management VLAN holds the second server, which runs Home Assistant and Frigate. The third VLAN is for IoT. It holds the smart-home gadgets, as well as the equipment for local smart-home devices using Z-Wave and Zigbee. It can reach the internet, but firewall rules isolate it from the other VLANs.

The gadgets can reach the internet, but they can't start a conversation with anything in the default or management VLANs. My phones and laptops can still reach the gadgets, so the apps that control them keep working. There are two exceptions I added on purpose. The gadgets can ask the Raspberry Pi for DNS lookups, and the doorbell needs to send its events, like rings and motion, to Home Assistant. Each is allowed to send exactly that and nothing else.

I set this up first with UniFi's older firewall, which is just a long list of rules. But you couldn't reorder that list without deleting rules and making them again, which made every change annoying. UniFi's newer zone-based firewall groups VLANs into zones and sets the rules between zones, so I upgraded to that. It's also much easier to see at a glance what's allowed.

## Letting the outside in, carefully

From the internet, the firewall only lets in two things. The first is web traffic for my apps, and only when it comes from Cloudflare. Everything else aimed at those ports is dropped, so someone who finds my home IP address can't skip Cloudflare and knock on the server directly. The second is Plex, which has its own opening because the Plex apps connect to the server directly.

## Making every device use my DNS

The router tells every device to use the Raspberry Pi for address lookup, but some devices ignore that and use their own built-in choice, usually Google. That would skip the ad blocking and send my browsing history out of the house. I don't like the idea of my home being a data collection hub for advertisers.

So the firewall blocks DNS traffic from every device to anywhere on the internet. The only exceptions are the Pi itself, which needs to do the real lookups, and a couple of devices I chose. Those exceptions have to come before the block in the firewall's order. Get that wrong and the whole house loses the internet.

## Getting in from away

When I'm away, I use WiFiman Teleport, the VPN built into the UniFi gateway. Once connected, my phone or laptop acts as if it were at home, and it still can't reach the smart-home gadgets. Nothing like the server's management page or remote login is open to the internet.
