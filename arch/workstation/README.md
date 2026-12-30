# Arch only on the 2018 Intel Mac mini

This is a post-install profile for Macmini8,1. The Arch runner instructions in the parent directory assume different disks and kernels. Skip those instructions and the runner bootstrap on this machine.

## Target and recovery

Arch will be the only installed OS. Keep the existing EFI System Partition for boot files. Reuse the space occupied by macOS, local Recovery and the Nix Store for Linux. No macOS partition or APFS resize is needed.

Arch supplies Linux driver updates. Some Apple firmware updates arrive through macOS, so applying a future update may require reinstalling macOS. The [T2 Linux roadmap](https://wiki.t2linux.org/roadmap/) recommends preparing a [bootable macOS installer](https://support.apple.com/en-us/101578) on a separate USB drive before removal. Test that it starts without initiating installation. It can stay offline. Internet Recovery is a fallback.

## Before changing the Mac

- Verify the keys you need on a separate trusted device or encrypted backup. In particular, confirm that the saved SOPS age identity can decrypt the repository secrets without displaying the plaintext. Check any SSH or signing keys you still use and confirm an independent way to sign in to GitHub. Never put private keys in Git, the Nix input directory or on the installer stick. All unpreserved files on the macOS volumes will be lost, including any local Git branches.
- Save the workstation bundle off this Mac if you want to restore the local branch. It is not on GitHub and the ISO does not contain it. The Linux user settings can be recreated from the template.
- Prepare a spare USB stick (8 GB or larger), wired keyboard, display and Ethernet. Confirm which device can be erased before writing the ISO. Disconnect the backup disk before installation.
- Follow [T2 pre-installation](https://wiki.t2linux.org/guides/preinstall/) for USB preparation and [Startup Security Utility](https://support.apple.com/en-us/102522). Skip the dual-boot partitioning instructions. Make these settings in Command-R Recovery while the macOS administrator account is available. Booting Linux requires allowing external media and setting Secure Boot to No Security, which reduces boot protection. Keep physical control of the Mac.
- Use Option at startup to test EFI Boot. Check keyboard, display, network and disk identification with `lsblk -o NAME,SIZE,MODEL,FSTYPE,MOUNTPOINTS`. Return to macOS to confirm it still boots. Follow the [firmware guide](https://wiki.t2linux.org/guides/wifi-bluetooth/) while macOS is available.

If macOS has been removed, method 5 in the firmware guide extracts wireless firmware from an Apple recovery image. Use Ethernet or USB tethering and choose Monterey through Sonoma as the guide specifies. This supplies wireless firmware only.

## Erase checkpoint in the live installer

Stop before formatting. Confirm independent access to the required keys, this guide and the bundle. Confirm the live installer sees the internal SSD and working networking. Identify the internal drive by model, capacity and partition contents, since earlier macOS measurements differed. Disconnect other storage except the boot USB. If the layout is unexpected, stop and recheck.

After explicit erase confirmation, select manual partitioning. Preserve the existing EFI System Partition without formatting it. Remove the confirmed macOS APFS partition and allocate the freed space to Arch. For GRUB, mount the EFI partition at /boot/efi with the kernel and initramfs on a separate sufficiently sized Linux /boot or on the unencrypted root filesystem. Use the matching EFI directory when installing GRUB. If encrypting root, plan the boot and unlock configuration before formatting. Do not reuse the runner disk recipe.

Use the [Arch T2 instructions](https://wiki.t2linux.org/distributions/arch/installation/) for the kernel, bootloader, fan control, sound and firmware. Use a minimal installation with Bash, Git, sudo, NetworkManager and a regular user with sudo access. Verify Ethernet and a successful boot from the installed system before continuing. Leave the display manager disabled for now.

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
