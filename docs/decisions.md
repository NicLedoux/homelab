# Decisions

Some choices in this setup aren't obvious from the config files. These are the reasons behind them.

**Why DNS is on its own Raspberry Pi.** It used to run on the main server, and every restart took the internet down for the whole house. A Pi that does nothing else stays up while I work on the server. I like that this is a separate entity from the normal stack, and takes practically no maintenance.

**Why I don't use Google or Cloudflare for DNS.** It's simpler, but it hands one company a complete list of every site visited on my network. Doing the lookups myself costs a few milliseconds the first time a site is visited, and after that the answer is remembered. It also lets me use AdGuard to block certain sites, and to see what data-hungry smart devices are up to, like my Samsung stove, which checks in with Samsung every minute. I can block the tracking they don't need. It also lets me block [certain TVs](https://www.youtube.com/watch?v=6IFVTcM28KA) from tracking what's on screen and reporting it to advertisers.

**Why the Proxmox management page isn't behind Traefik.** Traefik runs on the server that Proxmox manages. If it broke, I'd lose the very tool I need to fix it. So Proxmox is accessed directly, and only from home or over the VPN.

**Why passwords are kept in separate files.** Passwords stored as regular settings show up in places like Docker's status output. Keeping them in separate files that only the server can read avoids that. It's also what makes it possible to share these config files publicly.

**Why the cameras use the server's built-in graphics instead of extra hardware.** Frigate, the camera recorder, needs something fast to spot objects in the video, and most people buy a small add-on device for it. The second mini PC already has an Intel graphics chip that can do the job, so there was nothing extra to buy.

**Why the camera recordings stay at home.** The UniFi cameras send their video to both Frigate and Home Assistant, and the doorbell sends to Frigate using a user account that can only watch. Recording and detection happen on my own hardware. The camera passwords live in a protected file on the camera server, not in Frigate's settings. Also, I really dislike needing subscriptions for everything. I had a Ring subscription a few years ago, and when I let the subscription lapse due to absentmindedness, I lost all the history from that doorbell. Not with this setup.

**Why Home Assistant runs as its own virtual machine.** The simpler Docker version of Home Assistant can't install add-ons or update itself. Running the full version on the second server keeps those features, gives me snapshots I can roll back to, and keeps the smart home working while I'm working on the main server.
