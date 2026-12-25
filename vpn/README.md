# Home VPN exit nodes (WireGuard on Raspberry Pi)

Runbook for the WireGuard exit nodes running on Raspberry Pi boxes at home. Each box routes
client traffic out through its own home internet connection, so clients can appear to be at
home (for streaming, or for sites that require a local address).

This is a public repository. It contains placeholders only. The real values (public IPs,
domains, LAN addresses, peer list, DDNS token) live outside this repo, in a private place.

## Placeholders

| Placeholder | Meaning |
|---|---|
| `<BOX_HOST>` | Hostname of the Pi (e.g. `vpn-<city>`) |
| `<IP_LAN>` | Static LAN address reserved for the Pi in the gateway's DHCP |
| `<LAN_SUBNET>` | The home LAN in CIDR form (e.g. `192.168.1.0/24`) |
| `<IP_WAN>` | Public IPv4 of the home connection |
| `<DOMINIO_DDNS>` | DuckDNS subdomain for this home |
| `<TOKEN_DDNS>` | DuckDNS token (secret, never in the repo) |
| `<CHAVE_PUB_SERVIDOR>` | Public key of the Pi's WireGuard interface (not secret) |
| `<X>` | Second octet of this home's tunnel subnet, different in each home |
| `<IP_TUNEL>` | Tunnel address of an admin client (e.g. `10.<X>.0.2`) |

## Box layout

- Raspberry Pi 3B+ (or newer), Raspberry Pi OS Lite 64-bit, Ethernet to the gateway. Wi-Fi is not
  used for an exit node.
- The home connection must have a public IPv4 without CGNAT. Check the WAN address in the gateway
  app and compare it with an external "what is my IP" site. If the WAN address is in
  `100.64.0.0/10`, or the two addresses differ, the box cannot accept inbound connections.
- Gateway: reserve `<IP_LAN>` for the box in DHCP, and forward **UDP 51820 to `<IP_LAN>`**.
  **Do not use DMZ.** DMZ exposes every port on the box.
- Tunnel subnet: `10.<X>.0.0/24`, a different `<X>` for each home, because the same people and
  devices use more than one of these VPNs. The server is `10.<X>.0.1`. Clients take the next free
  address. Keep a list of assigned addresses in the private record.
- The Pi has no IPv6 forwarding. Client configs send `::/0` to the tunnel, and the Pi drops that
  traffic. IPv6-only destinations will fail. Most sites fall back to IPv4.

## Security decisions

These are deliberate. Change them only with a reason, and record the change in the private record.

| Decision | Reason |
|---|---|
| SSH password authentication disabled (`PasswordAuthentication no`) | Keys only. No password guessing. |
| SSH allowed only from named tunnel addresses and the LAN (`22/tcp`) | Port 22 is not open to the tunnel subnet as a whole. Each admin client is allowed by its own address. |
| Admin accounts have a key from GitHub and sudo | Admins log in with their own key. The key is fetched from their GitHub profile. |
| Tunnel clients can reach the home LAN | Intended. Clients can use local devices while connected. Anyone with a peer key gets LAN access, so only add peers you trust. |
| Default `deny incoming`, `deny routed` | Only UDP 51820 is open inbound. Forwarding is allowed only from `wg0` to `eth0`. |
| Automatic security updates, no automatic reboot | Security patches apply on their own. Reboots are manual, so the tunnel is not dropped unexpectedly. |
| fail2ban | Blocks repeated failed SSH attempts. |
| Raspberry Pi Connect not installed | No cloud remote-access service on the box. |

## Setting up a new box

1. Flash Raspberry Pi OS Lite 64-bit with Raspberry Pi Imager. Set hostname, a user with a
   password, SSH enabled, and timezone for the home city. Disable Raspberry Pi Connect.
2. Connect by cable. Reserve `<IP_LAN>` for the box in the gateway's DHCP settings.
3. Update the system and enable automatic security updates (`unattended-upgrades`).
   The default config only covers the Debian origins, which leaves out the kernel, firmware and
   other packages from the Raspberry Pi repository. Add it (that repository has no separate
   security channel, so all of its updates apply):
   ```
   sudo tee /etc/apt/apt.conf.d/52unattended-upgrades-rpi > /dev/null <<'EOF'
   Unattended-Upgrade::Origins-Pattern {
       "origin=Raspberry Pi Foundation,codename=${distro_codename}";
   };
   EOF
   ```
4. Install WireGuard and enable IP forwarding:
   ```
   sudo apt install -y wireguard
   echo 'net.ipv4.ip_forward=1' | sudo tee /etc/sysctl.d/99-wireguard.conf
   sudo sysctl -p /etc/sysctl.d/99-wireguard.conf
   ```
5. Generate the server key pair. Keep the private key on the box only:
   ```
   sudo sh -c 'umask 077; wg genkey > /etc/wireguard/server_private.key'
   sudo sh -c 'wg pubkey < /etc/wireguard/server_private.key > /etc/wireguard/server_public.key'
   ```
6. Create `/etc/wireguard/wg0.conf` (mode 600). Use the server address `10.<X>.0.1/24`,
   `ListenPort = 51820`, the private key, and the MASQUERADE rules on the outbound interface:
   ```
   [Interface]
   Address = 10.<X>.0.1/24
   ListenPort = 51820
   PrivateKey = <kept on the box>
   PostUp = iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
   PostDown = iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE
   ```
   Check the outbound interface name with `ip route | grep default`. If it is not `eth0`, change
   both `PostUp` and `PostDown`, or the NAT rule will fail silently.
7. Firewall:
   ```
   sudo apt install -y ufw
   sudo ufw default deny incoming
   sudo ufw default allow outgoing
   sudo ufw allow from <LAN_SUBNET> to any port 22 proto tcp
   sudo ufw allow 51820/udp
   sudo ufw route allow in on wg0 out on eth0
   sudo ufw enable
   ```
   Do not add a general rule for the tunnel subnet. Add SSH access per admin address (below).
8. Start the tunnel at boot:
   ```
   sudo systemctl enable --now wg-quick@wg0
   ```
9. DDNS (DuckDNS): create the subdomain, then run an updater from cron every 5 minutes. Keep the
   token in a file readable only by the box user (`chmod 600`), not in the script. Check the log
   for `OK`.

## Adding a client (peer)

On the new device, in the WireGuard app, create an empty tunnel. The app generates the key pair.
Send only the **public key** to the box admin. Never send the private key.

On the box, add the peer with the next free address:

```
sudo vi /etc/wireguard/wg0.conf
```

```
[Peer]
# <owner> - <device>
PublicKey = <PUBLIC_KEY_OF_CLIENT>
AllowedIPs = 10.<X>.0.<N>/32
```

Apply the change without dropping existing sessions:

```
sudo sh -c 'umask 077; wg-quick strip wg0 > /tmp/wg0-strip.conf'
sudo wg syncconf wg0 /tmp/wg0-strip.conf
sudo rm /tmp/wg0-strip.conf
sudo wg show
```

Give the client this configuration (the client's private key stays in its own app):

```
[Interface]
PrivateKey = <filled in by the app>
Address = 10.<X>.0.<N>/32
DNS = 1.1.1.1

[Peer]
PublicKey = <CHAVE_PUB_SERVIDOR>
Endpoint = <DOMINIO_DDNS>.duckdns.org:51820
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25
```

Verify on the box: `sudo wg show` lists the peer with a recent `latest handshake`.

Client on Linux with NetworkManager: import the file with
`sudo nmcli connection import type wireguard file <file>`, then set `connection.autoconnect no`.

## Giving a person admin (SSH) access

1. Create the account, with sudo and a temporary password, and set the password to expire:
   ```
   sudo adduser --disabled-password --gecos "" <user>
   sudo usermod -aG sudo <user>
   sudo passwd <user>
   sudo chage -d 0 <user>
   ```
   Send the temporary password through a private channel, never in a repo or chat.
2. Install the person's keys from their GitHub profile:
   ```
   sudo install -d -m 700 -o <user> -g <user> /home/<user>/.ssh
   curl -fsSL https://github.com/<github-user>.keys | sudo tee /home/<user>/.ssh/authorized_keys > /dev/null
   sudo chown <user>:<user> /home/<user>/.ssh/authorized_keys
   sudo chmod 600 /home/<user>/.ssh/authorized_keys
   sudo wc -l /home/<user>/.ssh/authorized_keys
   ```
   The count must be at least 1. Check the keys belong to the right person.
3. Allow SSH from that person's tunnel address only (they must already be a peer):
   ```
   sudo ufw allow from 10.<X>.0.<N> to any port 22 proto tcp
   ```
4. Test from the person's device, with the tunnel up: `ssh <user>@10.<X>.0.1`.
5. The person should run `passwd` right after first login.

## Removing a client

Remove its `[Peer]` block from `wg0.conf` and apply with `syncconf` (above). Its key stops working
immediately. If it had SSH access, remove that rule too:
```
sudo ufw status numbered
sudo ufw delete <number>
```

## Maintenance

- Check the log of the DDNS updater, and `sudo wg show`, after power or network outages.
- Review `sudo ufw status numbered` after every change. Keep SSH rules per address.
- `sudo apt list --upgradable` now and then. Security updates apply automatically.
- Reboots are manual. Plan them when no one is using the tunnel.

## Private record (not in this repo)

Keep, outside this repo: real public IPs, domains, DDNS token, LAN addresses, the list of peers
with their tunnel addresses and owners, and the gateway settings. The private record is the
source of truth for what is actually configured on each box.
