# Arch workstation on the 2018 Intel Mac mini

This is a post-install profile for Macmini8,1. The Arch runner instructions in the parent directory assume different disks and kernels. Skip those instructions and the runner bootstrap on this machine.

## Before changing the Mac

- Verify the keys you need on a separate trusted device or encrypted backup. In particular, confirm that the saved SOPS age identity can decrypt the repository secrets without displaying the plaintext. Check any SSH or signing keys you still use and confirm an independent way to sign in to GitHub. Never put private keys in Git, the Nix input directory or on the installer stick. A keys-only backup leaves all other local data at risk during partitioning.
- Save the workstation bundle off this Mac if you want to restore the local branch. It is not on GitHub and the ISO does not contain it. The Linux user settings can be recreated from the template.
- Prepare a spare USB stick (8 GB or larger), wired keyboard, display and Ethernet. Confirm which device can be erased before writing the ISO. Disconnect the backup disk before installation.
- Follow [T2 pre-installation](https://wiki.t2linux.org/guides/preinstall/) for USB preparation and Startup Security Utility. Booting Linux requires allowing external media and setting Secure Boot to No Security, which reduces boot protection. Keep physical control of the Mac.
- Use Option at startup to test EFI Boot. Check keyboard, display, network and disk identification with `lsblk -o NAME,SIZE,MODEL,FSTYPE,MOUNTPOINTS`. Return to macOS to confirm it still boots. Follow the [firmware guide](https://wiki.t2linux.org/guides/wifi-bluetooth/) while macOS is available.

## Installation boundary

Keep bootable macOS for Apple firmware updates and recovery. Use Arch as the default operating system. Aim for about 100 GB for macOS only if cleanup and a fresh APFS limits check allow it. The previous recommended minimum was about 240 GB, so leave extra room above the current recommended minimum for updates. Give Arch the remaining available space. See the [T2 Linux roadmap](https://wiki.t2linux.org/roadmap/). Arch updates its own drivers. The wireless firmware guide also offers method 5 without an installed macOS.

Before resizing, verify the keys and confirm the live partition map, APFS capacity and resize limits agree. Recheck after any macOS updates. Avoid resizing while any disk operation is active. For dual boot, create a separate partition in macOS Disk Utility only after confirming the desired sizes. Preserve the Apple APFS container and existing EFI filesystem. Never use automatic whole-disk partitioning for dual boot. Recheck the target by size and model before formatting anything.

Use the [Arch T2 instructions](https://wiki.t2linux.org/distributions/arch/installation/) for the kernel, bootloader, fan control, sound and firmware. Use a minimal installation with Bash, Git, sudo, NetworkManager and a regular user with sudo access. Verify Ethernet and a successful boot from the installed system before continuing. Leave the display manager disabled for now. Test both Arch and macOS from the Option boot picker. Set Arch as the default by holding Control while selecting its boot entry in Startup Manager. Confirm a normal restart boots Arch and Option still lets you select macOS.

## After booting installed Arch

Use a login terminal as the new user. If using the local bundle, clone it from the backup first, replacing the path with its actual location.

```bash
git clone -b feat/macmini-arch-workstation /path/to/dotfiles.bundle ~/dotfiles
cd ~/dotfiles
git remote set-url origin https://github.com/kourtni/dotfiles.git
scripts/bootstrap-arch-workstation.sh --plan
scripts/bootstrap-arch-workstation.sh --packages
```

Review pacman's full upgrade transaction. The package stage starts the Nix daemon and creates the user Nix settings only if absent. If an existing nix.conf is preserved, make sure it enables nix-command and flakes. Log out and back in. Then run the following in Bash.

```bash
cd ~/dotfiles
mkdir -p ~/.config/dotfiles
(set -C; cat user-config.nix.template > ~/.config/dotfiles/user-config.nix)
```

Edit the new file. Use your Linux login, /home/<login>, x86_64-linux, uid = null and your Git name and email. Keep stateVersion consistent with your previous configuration. Only this nonsecret file belongs in the override directory because Nix imports the entire directory.

Restore the original age key from encrypted storage to ~/.config/sops/age/keys.txt, owned by your account with mode 600. Do not generate a replacement for existing encrypted secrets. Review the repository's Home Manager activation hooks, including CLI downloads, before switching.

```bash
cd ~/dotfiles
scripts/bootstrap-arch-workstation.sh --activate
systemctl --user status sops-nix.service
systemctl status t2fanrd.service
systemctl --failed
```

Resolve activation or service failures before rebooting. Home Manager moves conflicting files to timestamped .hm-backup files. SDDM is enabled for the next boot. Select Hyprland. Bash starts Fish interactively. Super+Q opens Kitty, Super+R opens Wofi, Super+/ shows bindings, and Super+B prefers Chrome with Chromium as fallback. Check Waybar, screenshots, audio, Wi-Fi, Bluetooth, cooling, sleep and a second cold boot. Keep backups until the restored workstation is verified.

For later user configuration changes run `hm-rebuild` from Fish. Keep the local branch until its changes are incorporated upstream.

## Podman on Arch

The package stage installs [Podman](https://archlinux.org/packages/extra/x86_64/podman/). Run it directly as the desktop user. The macOS VM is unnecessary on this Linux installation. This is a fresh container store. Rebuild or pull images and restore any required application data separately.

Check the user's subordinate ID allocations and rootless operation from a fresh login.

```bash
grep "^$(id -un):" /etc/subuid /etc/subgid
podman info --format '{{.Host.Security.Rootless}}'
podman images
podman volume ls
```

If either mapping is missing, arrange non-overlapping subordinate UID and GID ranges for the user before starting containers. The rootless check should print true. No system-wide Docker socket or privileged container service is enabled by this profile.
