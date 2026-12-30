#!/usr/bin/env bash
# Post-install only. Run as the desktop user on the installed T2 Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
manifest=arch/workstation/packages.txt
fail() { echo "$*" >&2; exit 1; }
[[ $# -le 1 ]] || fail "Use one stage at a time."
case "${1:---plan}" in
  --plan)
    echo "Installed Arch only. --packages installs and upgrades with pacman, then starts Nix."
    cat "$manifest"
    echo "--activate builds and switches Home Manager, then enables SDDM for next boot."
    exit ;;
  --packages|--activate) ;;
  *) fail "Usage: $0 [--plan|--packages|--activate]" ;;
esac
[[ $(uname -sm) == 'Linux x86_64' && -f /etc/arch-release && ! -d /run/archiso ]] ||
  fail "Requires installed x86_64 Arch Linux."
(( EUID != 0 )) || fail "Run as your desktop user, not root."
[[ $(cat /sys/class/dmi/id/product_name) == Macmini8,1 ]] || fail "Expected Macmini8,1."
pacman -Q linux-t2 >/dev/null || fail "Finish the T2 kernel installation first."
if [[ $1 == --packages ]]; then
  mapfile -t packages < "$manifest"
  sudo pacman -Syu --needed "${packages[@]}"
  sudo systemctl enable --now nix-daemon.service
  mkdir -p "$HOME/.config/nix"
  conf="$HOME/.config/nix/nix.conf"
  if [[ ! -e $conf && ! -L $conf ]]; then
    (set -C; echo 'extra-experimental-features = nix-command flakes' > "$conf")
  else
    echo "Existing nix.conf preserved. Check nix-command and flakes before using hm-rebuild."
  fi
  echo "Log out and back in, restore your local configuration, then run --activate."
  exit
fi
config="$HOME/.config/dotfiles"
key="$HOME/.config/sops/age/keys.txt"
[[ -f $config/user-config.nix && -s $config/user-config.nix ]] || fail "Create $config/user-config.nix from user-config.nix.template."
[[ -f $key && -s $key && -O $key && $(stat -Lc %a "$key") =~ ^[46]00$ ]] ||
  fail "Restore your age key with owner-only permissions before activation."
# The entire override directory becomes a Nix input.
shopt -s dotglob nullglob
files=("$config"/*)
[[ ${#files[@]} == 1 && ! -L $config/user-config.nix ]] || fail "Keep only a regular user-config.nix in $config."
export NIX_CONFIG="${NIX_CONFIG:-}
extra-experimental-features = nix-command flakes"
nix store info >/dev/null
nix-instantiate --eval --strict --expr '
  let c = import ./lib/validate-user-config.nix {}
            (import (builtins.toPath (builtins.getEnv "HOME" + "/.config/dotfiles/user-config.nix")));
  in assert c.username == builtins.getEnv "USER";
     assert c.homeDirectory == builtins.getEnv "HOME";
     assert (c.system or "x86_64-linux") == "x86_64-linux";
     assert c.git.name != "Your Full Name" && c.git.email != "your.email@example.com";
     true' >/dev/null
args=(--override-input user-config "path:$config" --no-write-lock-file)
target=".#$(id -un)@x86_64-linux"
nix run "${args[@]}" .#home-manager -- switch -B "$PWD/scripts/hm-backup" --flake "$target" "${args[@]}"
sudo systemctl enable sddm.service
echo "Check systemctl --user status sops-nix.service before rebooting."
