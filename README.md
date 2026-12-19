# Homelab

My home server and network: an Unraid box running about 30 containers behind a reverse proxy and Cloudflare, on a MikroTik network. It's where I try things before I'd trust them at work.

## Hardware

- AMD Ryzen Threadripper 2970WX (24 cores, 48 threads) on an ASRock X399 Taichi
- NVIDIA GTX 1050 Ti, shared by Frigate, Plex, Immich and Fireshare
- Unraid 7.4, with appdata on SSD and media and bulk data on a btrfs pool
- MikroTik hAP ax³ router running RouterOS 7

## Network

- **Traffic priority:** an fq_codel queue tree caps downloads just under the line rate, so the queue builds on the router instead of at the ISP. Mangle rules mark each connection by device: my gaming PC gets first claim on bandwidth, everything else comes next, and the Unraid server goes last with a 50 Mb/s floor. I started with CAKE, but it maxed out one router core at about 400 Mb/s. fq_codel shapes about 880 Mb/s with no added latency under load.
- **Split-horizon DNS:** each service has one hostname. On the LAN, the router resolves it straight to Nginx Proxy Manager. Outside, Cloudflare answers.
- **Remote access:** I administer the network over MikroTik's Back To Home (WireGuard) VPN. Public services come in through Cloudflare, either over a Cloudflare Tunnel or through DNS-only records that the DDNS container keeps pointed at my home IP.

## Services

| Service | Image | Docker network | Notes |
| --- | --- | --- | --- |
| Nginx Proxy Manager | `jc21/nginx-proxy-manager` | bridge | Reverse proxy and Let's Encrypt certificates for every service. Capped at 1 GB of memory. |
| Cloudflare Tunnel | `cloudflare/cloudflared` | bridge | Publishes services without opening inbound ports. |
| Cloudflare DDNS | `timothyjmiller/cloudflare-ddns` | bridge | Keeps DNS-only records pointed at my home IP (IPv4 only). |
| Vaultwarden | `vaultwarden/server` | vaultwarden | Self-hosted, Bitwarden-compatible password manager. |
| Frigate | `blakeblackshear/frigate:stable-tensorrt` | frigate | NVR with object detection on the GPU. See [`frigate/config.yaml`](frigate/config.yaml). |
| Home Assistant | `home-assistant/home-assistant:stable` | host | Home automation. Host networking for device discovery. |
| Immich | `imagegenius/immich:cuda` | immich | Photo backup, with machine learning on the GPU. |
| PostgreSQL | `immich-app/postgres:16-vectorchord0.3.0` | immich | Immich's database, with the VectorChord extension for search. |
| Valkey | `valkey/valkey` | immich | Immich's cache and job queue, with a health check. |
| Plex | `plexinc/pms-docker` | host | Media server with NVENC hardware transcoding, transcoding into RAM (`/dev/shm`). |
| Tautulli | `tautulli/tautulli` | servarr | Plex monitoring and stats. |
| Wizarr | `wizarrrr/wizarr` | servarr | Invite flow for sharing Plex with family and friends. |
| Stirling PDF | `stirlingtools/stirling-pdf` | tools | PDF toolkit. |
| IT-Tools | `sharevb/it-tools` | tools | Developer and admin utilities. |
| FileBrowser Quantum | `gtsteffaniak/filebrowser` | tools | Web file manager. |
| Fireshare | `shaneisrael/fireshare` | fireshare | Game clip sharing with GPU transcoding. |
| Crafty 4 | `arcadiatechnology/crafty-4` | crafty | Minecraft server manager. |

## Design choices

- **One network per app stack.** Immich, Vaultwarden, Frigate, the tools and the rest each get their own Docker network, so containers only reach what they need.
- **GPU budget.** The 1050 Ti has 4 GB of VRAM, so Frigate runs object detection on the GPU and moves audio transcription to the CPU with a smaller model. Semantic search and face recognition stay off.
- **Secrets stay in Unraid.** Passwords, API keys and tokens live in the container templates on the server, never in this repo.

## Frigate

[`frigate/config.yaml`](frigate/config.yaml) is the live config with credentials replaced by `FRIGATE_` environment variables. The camera is a Reolink E1 Zoom streaming 4K H.265 over Wi-Fi:

- The full-resolution H.265 main stream goes to disk with no re-encode.
- The H.264 sub stream feeds a YOLO-NAS model (ONNX) for detection.
- Recordings keep 3 days of continuous footage, 7 days of motion and 30 days of alerts and detections.

go2rtc couldn't parse the camera's enhanced-FLV H.265 stream, so both streams come in over plain RTSP.

## Things I've fixed

- **GPU containers:** recovered them after an NVIDIA driver update broke NVML.
- **Log spam:** PCIe AER errors were flooding the log on the X399 board. Silenced with `pci=noaer`.
- **Lockups:** chasing random lockups with BIOS changes (Power Supply Idle Control, onboard Wi-Fi disabled) and `pcie_aspm=off` on the boot line.
- **docker.img filling up:** [`scripts/docker-log-size.sh`](scripts/docker-log-size.sh) finds runaway container logs.

## Scripts

Both run from the Unraid User Scripts plugin.

- [`scripts/monthly-btrfs-scrub.sh`](scripts/monthly-btrfs-scrub.sh): monthly scrub of the btrfs data pool.
- [`scripts/docker-log-size.sh`](scripts/docker-log-size.sh): lists the largest container logs.

## License

[MIT](LICENSE)
