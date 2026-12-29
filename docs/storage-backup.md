# Storage and backups

When I first set up my media server, my music and audiobooks played straight from the Synology NAS. I quickly found out that when hard drives are asleep, it takes them a while to spin back up before reading a file. Every time I pressed play, there was a 5 to 30 second wait while the drives spun back up. That got annoying fast.

So I moved music, audiobooks, photos and app data onto a fast 2 TB SSD inside the Geekom, and the NAS became the backup for all of it. Larger media files like movies still live on the NAS, where a few seconds of spin-up matters less. Playback of everything else starts right away now, and the NAS drives get a lot less wear.

## The nightly backup

Every night at 2 a.m., a [script](../proxmox/rsync-backup.sh) on the server copies the SSD to the NAS, always in that direction and never the other way. Each folder is copied on its own, so if one fails, the rest still run. I get a one-line email saying whether it worked, and the detailed log is kept for a month.

A straight copy has one big weakness though. If a file gets deleted, or the Plex database gets corrupted, that night's copy faithfully copies the damage over the only good backup. So for the Plex settings and Nextcloud, anything that gets changed or deleted is first moved into a dated folder on the NAS and kept for two weeks. That gives me time to notice and get the old version back. Music and books are large and rarely change, so they're simple copies.

Proxmox makes its own full backups too: the whole Docker container once a week, and the Home Assistant virtual machine every night, since I am constantly tinkering with it. If the server's main drive ever failed, I could restore the whole stack, not just the files.

## The 210 GB bug

A while after setting this up, I noticed every nightly run was copying around 210 GB, even on nights when nothing had changed. It turned out the network share on the NAS was losing each file's "last modified" time during the copy. The next night, every file looked new, so it was copied again. After some testing, one setting that writes directly into the existing file instead of a temporary copy kept the times correct. Now each run only copies what has actually changed.

## Offsite

Once a week, rclone sends an encrypted copy of my photos and music to Backblaze B2, so losing the house wouldn't mean losing them. Everything else, like Nextcloud and the Plex settings, still only has the copies at home, so that's next. The weekly container backup includes the databases, but a week is a long time to lose, so nightly database dumps are on the to-do list too.
