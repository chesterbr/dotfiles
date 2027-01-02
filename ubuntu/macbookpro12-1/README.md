# Ubuntu on a MacBookPro12,1 (13", early 2015): performance tweaks

For this model only, to redo after a reinstall. `./install` doesn't apply any of them.
Tested on Ubuntu 26.04 with LUKS full-disk encryption.

## Firefox: only H.264 video

The Iris 6100 decodes H.264 and VP8 in hardware, but not VP9 or AV1. In `about:config`, set to
`false`:

- `media.mediasource.vp9.enabled`
- `media.av1.enabled`

Firefox Sync doesn't carry these to other machines by default. An extension such as
enhanced-h264ify would sync, and would force H.264 on those too.

To check: YouTube's "Stats for nerds" (right-click the video) shows `avc1` under Codecs.

## zswap

```bash
echo 'GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT zswap.enabled=1"' | sudo tee /etc/default/grub.d/zswap.cfg
sudo update-grub
```

## 16 GB swap

The installer creates 4 GB, which Android Studio plus the emulator can fill. `/etc/fstab` already
points to `/swap.img`, so it needs no change.

```bash
sudo swapoff /swap.img
sudo fallocate -l 16G /swap.img
sudo chmod 600 /swap.img
sudo mkswap /swap.img
sudo swapon /swap.img
```

To check: `swapon --show` reports 16G.

## No kdump, reboot after a kernel panic

Ubuntu's kdump can't save a crash report here: its initramfs can't unlock LUKS, so a panic ends at a
busybox prompt, with no keyboard because it boots without USB. Disabling it also frees the 512 MB of
RAM it reserves. With `kernel.panic`, the machine reboots to the disk password prompt instead.

```bash
sudo systemctl disable --now kdump-tools
sudo sed -i 's/^GRUB_CMDLINE/#&/' /etc/default/grub.d/kdump-tools.cfg
sudo update-grub
echo 'kernel.panic = 10' | sudo tee /etc/sysctl.d/90-panic-reboot.conf
sudo sysctl --system
sudo reboot
```

To check: `cat /sys/kernel/kexec_crash_size` shows `0` and `sysctl kernel.panic` shows `10`.

## TRIM through LUKS

LUKS blocks TRIM by default, so `fstrim.timer` does nothing for `/`. Allowing it reveals which
blocks are free to anyone with the disk; the contents stay encrypted.

In `/etc/crypttab`, add `discard` to the options of the root volume (`luks` becomes
`luks,discard`), then:

```bash
sudo update-initramfs -u
sudo reboot
```

To check: `sudo fstrim -v /` reports how much it trimmed.
