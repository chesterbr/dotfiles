# Hosts

Machines I run and how to reach them. General/personal, so it lives here and imports into every
project via `CLAUDE.md`. This repo is **public**: no IPs, MACs, keys, or anything secret here.

## Two different "Bazzite" boxes

I have two separate machines running Bazzite (the Fedora-based gaming distro). They are NOT the
same host. They are named `steam-br` and `steam-ca` (the suffix says which one), so never assume which
one is meant: identify by name/hardware, and ask if it's ambiguous.

- **`steam-ca`** = a laptop that came with Windows, which I partitioned to install Bazzite. Until I rename it, it still advertises itself as
  `bazzite.local`.
- **`steam-br`** = a 16-inch MacBook.

### `steam-ca` — laptop partitioned for Bazzite

- **Reach:** mDNS on its LAN (dynamic IP): `bazzite.local` until renamed to `steam-ca.local`. Chassis reports as a laptop.
- **SSH:** user `ksa`, key auth via the 1Password SSH agent (first connect may need a desktop
  approval; if signing fails, retry without `BatchMode`). `ksa` is in `wheel` but sudo requires a
  password, so there's no non-interactive root: for root changes, hand me the commands to run in a
  root shell (or paste them there) rather than expecting passwordless sudo.
- **Wake-on-controller** (custom setup so a Bluetooth controller wakes it from suspend; all files
  live on the box, not in this repo):
  - `/etc/udev/rules.d/90-ax201-bt-wake.rules` — USB remote-wakeup on the Intel AX201 BT radio.
    This is the actual wake source and fires on *any* BT reconnect.
  - `bt-wake-allowed.service` + `systemd-suspend.service.d/bt-wake-allowed-hook.conf`
    (`ExecStartPost`) + `/usr/local/bin/bt-wake-allowed-restore.sh` — re-apply BlueZ
    `WakeAllowed=true` on known controllers at boot and after each resume (BlueZ keeps resetting it).
  - `systemd-suspend.service.d/bt-disconnect-hook.conf` (`ExecStartPre`) +
    `/usr/local/bin/bt-disconnect-controllers.sh` (added 2026-09-12) — cleanly disconnect connected
    `Icon: input-gaming` controllers before suspend, so a still-powered pad doesn't immediately
    auto-reconnect and wake the box back up. Wake stays armed, so a deliberate button press still
    wakes it. Confirmed working.

### `steam-br` — MacBook 16"

- A separate Bazzite install on a 16-inch MacBook (MacBookPro16,1), renamed from `bazzite` on 2026-12-05.
- **Reach:** mDNS `steam-br.local` on its LAN, user `chester`; `ssh steam-br` via the alias in
  the untracked `~/.ssh/config.local`.
- **Setup from scratch:** `sudo hostnamectl set-hostname steam-br`, then the SSH alias above. SSH
  goes through the 1Password agent, so a locked agent makes `ssh steam-br` hang or fail with
  "agent refused operation": unlock it first.
- **Wake-on-controller and faster resume:** files and install steps are in
  [`bazzite/macbookpro16-1/`](../bazzite/macbookpro16-1/README.md). Its Bluetooth adapter is not
  on USB, so the `steam-ca` setup doesn't apply. The Xbox controller also needs `Privacy=off` in
  `/etc/bluetooth/main.conf` and a fresh pairing; the README explains why.

## Hostinger VPS (production)

The server that runs cruzalinhas, Toronto Transit (totransit) and the miniTruco server. It is
provisioned and configured entirely by [chester-ansible-configs](https://github.com/chesterbr/chester-ansible-configs);
its README has the steps to rebuild it.

- **Reach:** DNS `prod.chester.me`. Always use the name, never the IP, since the IP changes when the
  server is replaced. The apps have their own records (`cruzalinhas`, `totransit` and `minitruco`
  under `chester.me`).
- **SSH:** key auth (the keys published on my GitHub account); login details are in
  chester-ansible-configs.
- **What runs:** nginx in front of the apps, all managed by the playbooks.
- **Plan:** Hostinger KVM 2 (2 vCPU, 8 GB), Ubuntu 26.04, prepaid for two years from 2026-10-17. It
  replaced a previous KVM 2 whose renewal I cancelled (it expires on 2026-11-09).
- **Replacing it:** point `prod.chester.me` at the new IP first, run the playbooks, validate, then
  move the three app records.
