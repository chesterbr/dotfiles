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
