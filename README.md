# Kourtni's Dotfiles

A portable, reproducible development environment configuration using Nix flakes and Home Manager with secure secrets management.

## ✨ Features

- **🖥️ Multi-Platform Support**: Works on Linux, macOS, WSL, and various architectures
- **🔒 Secure Secrets Management**: Encrypted secrets using sops-nix and age encryption
- **🐚 Modern Shell**: Fish shell with Starship prompt and vi key bindings
- **🎨 Beautiful Terminal**: Gruvbox Dark theme with Nerd Fonts
- **🔧 Development Tools**: Node.js, npm, git, Claude Code CLI auto-installation
- **📦 Reproducible**: Declarative configuration with Nix flakes
- **⚡ Fast Setup**: One-command installation on any supported system

## 🚀 Quick Start

### Prerequisites

- [Nix package manager](https://nixos.org/download.html) with flakes enabled
- [Home Manager](https://github.com/nix-community/home-manager) (installed automatically)

### Setup Your Configuration

1. **Clone the repository**:
   ```bash
   git clone https://github.com/kourtni/dotfiles.git
   cd dotfiles
   ```

2. **Create your user configuration**:
   ```bash
   mkdir -p "$HOME/.config/dotfiles"
   # Refuses to overwrite an existing file.
   (set -C; cat user-config.nix.template > "$HOME/.config/dotfiles/user-config.nix")
   # Edit ~/.config/dotfiles/user-config.nix with your username, email, etc.
   ```
   On macOS, also set `uid` to the output of `id -u` so nix-darwin can make
   fish your login shell (see [Login shell](#login-shell)).

3. **Install**:
   
   **IMPORTANT**: You must specify your system architecture:
   
   **For macOS/Darwin users:**
   ```bash
   # Intel Mac:
   nix run .#home-manager -- switch --flake .#$(whoami)@x86_64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
   
   # Apple Silicon (M1/M2/M3):
   nix run .#home-manager -- switch --flake .#$(whoami)@aarch64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
   ```
   
   **For Linux/WSL users:**
   ```bash
   # x86_64 Linux:
   nix run .#home-manager -- switch --flake .#$(whoami)@x86_64-linux --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
   
   # ARM64 Linux:
   nix run .#home-manager -- switch --flake .#$(whoami)@aarch64-linux --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
   ```
   
   **For NixOS users:**
   ```bash
   nixos-rebuild switch --sudo --flake .#wsl --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
   ```

### Local configuration input

Every rebuild must pass these flags (included in the examples below):

```bash
--override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
```

The input is the **directory** containing `user-config.nix`. It stays outside
this checkout, so ordinary Git commits, pulls, and branch switches do not
include or overwrite your settings. `--no-write-lock-file` keeps the local path
and content hash out of the repository's lock file. No `--impure` flag is needed.
The default input deliberately fails with setup instructions when a configuration
is required; it never silently selects a sample user.

Use the same flags when building directly from `github:kourtni/dotfiles`.
After activation, `hm-rebuild` includes them automatically. If your configured
`username` differs from `whoami`, use that username in the output selector.

## 🖥️ Supported Platforms

The configuration automatically detects your platform and adapts accordingly:

| Platform | Architecture | Detection | Status |
|----------|-------------|-----------|--------|
| NixOS | x86_64, aarch64 | `nixos` | ✅ |
| NixOS on WSL | x86_64 | `nixos-wsl` | ✅ |
| Linux + Nix | x86_64, aarch64 | `linux` | ✅ |
| Linux + Nix on WSL | x86_64 | `linux-wsl` | ✅ |
| macOS + Nix | x86_64, aarch64 | `darwin` | ✅ |

**Platform Variables Available:**
- `SYSTEM_TYPE`: One of the detection values above
- `IS_NIXOS`: `true` on NixOS, `false` on other Linux distros
- `IS_WSL`: `true` in WSL environments, `false` on native systems

## 📁 Project Structure

```
dotfiles/
├── flake.nix                    # Main flake configuration
├── flake.lock                   # Locked dependencies
├── config-default/              # Fails with setup instructions unless overridden
├── user-config.nix.template     # Template for user configuration
├── home/
│   ├── default.nix              # Main home-manager configuration
│   ├── programs.nix             # Program configurations (git, fish, etc.)
│   ├── platforms.nix            # Platform-specific settings and detection
│   ├── hosts/                   # Host-specific overrides
│   ├── secrets/                 # Encrypted secrets (sops-nix)
│   └── starship-settings-from-toml.nix  # Starship prompt config
├── nixos/
│   ├── configuration.nix        # NixOS system configuration
│   └── wslconfig                # Reference .wslconfig for the Windows host (WSL only)
├── arch/                        # Arch Linux host layer for the GitHub Actions runner boxes
│   ├── pkglist-native.txt       # Explicit pacman packages
│   ├── pkglist-aur.txt          # Explicit AUR packages
│   └── zram-generator.conf      # zram swap config
├── scripts/
│   ├── bootstrap-arch-runner.sh # Turn a fresh Arch install into a runner box
│   └── hm-backup                # Home Manager backup command for conflicting files
└── README.md
```

## 🖥️ MCP Servers

This repository doesn't install or configure any MCP servers. Add them per
project, in that project's own MCP configuration (for Claude Code, a
`.mcp.json` or `claude mcp add`), so each project gets only the servers it
needs.

What this repository does supply is a GitHub credential. A server that
authenticates with a bearer header resolves `GITHUB_PERSONAL_ACCESS_TOKEN` from
its own process environment, and any client launched from a shell inherits the
export described in Secrets Management, whichever client it is.

## NixOS Hardware Configuration

The WSL configuration doesn't use a `hardware-configuration.nix`. WSL itself
sets up the root disk, swap and its runtime mounts (`/usr/lib/wsl/*`,
`/lib/modules/<kernel>`, `/mnt/wslg`, ...), and NixOS-WSL doesn't need a root
filesystem entry. A file generated by `nixos-generate-config` inside WSL lists
those runtime mounts as NixOS-managed filesystems, which breaks on the next
switch (the GPU driver share gets unmounted, and the modules path goes stale
when Windows updates the WSL kernel), so don't import one.

Without it the flake reads nothing from `/etc`, so it builds in pure mode and
`--impure` isn't needed.

## WSL Host Configuration

On WSL, some settings live on the **Windows** side in `%USERPROFILE%\.wslconfig` and
cannot be managed by Nix. `nixos/wslconfig` is a documented reference copy; it enables
`autoMemoryReclaim` so a long-running VM doesn't fragment its memory until new
terminals fail with `Wsl/Service/0x8007274c`, and caps VM RAM.

1.  **Copy it to your Windows user profile** (from inside WSL):
    ```bash
    cp nixos/wslconfig "$(wslpath "$(powershell.exe -NoProfile -Command '$env:USERPROFILE' | tr -d '\r')")/.wslconfig"
    ```
2.  **Adjust `memory=`** to roughly half your host's RAM.
3.  **Restart the VM** from PowerShell so it takes effect:
    ```powershell
    wsl --shutdown
    ```

## Arch Linux Runner Hosts

The `builder-linux*` GitHub Actions runners are plain Arch Linux boxes with
standalone Home Manager on top. The Arch layer (package lists, zram config)
lives in `arch/`, and `scripts/bootstrap-arch-runner.sh` turns a fresh Arch
install into a fully configured runner. See `arch/README.md` for the steps.

## 🔧 Configuration Details

### Shell Environment

- **Shell**: Fish with vi key bindings
- **Prompt**: Starship with custom Gruvbox theme
- **Editor**: Neovim (set as `$EDITOR`)
- **Aliases**: `ll`, `gs` (git status), `t <name>` (attach to or create a named tmux session), `rebuild` (applies the configuration with the right command for the host), `hm-rebuild` (auto-detects system architecture)
- **GitHub token**: `GITHUB_PERSONAL_ACCESS_TOKEN`, exported from the `github/mcp_token` secret when it is present and readable (see Secrets Management)

### Development Tools

- **Node.js**: Version 24 with npm
- **Git**: Configured with secrets management
- **Claude Code**: Auto-installed CLI tool
- **DeepSeek Harness**: Auto-installed `dsh` CLI (see below)
- **VS Code**: Platform-aware PATH integration
- **Fonts**: Multiple Nerd Fonts for terminal icons (auto-installed on Linux, manual install required on macOS)

### DeepSeek Harness (`dsh`)

The [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) agent
harness is auto-installed into `~/.npm-global` like Claude Code, with two
quirks handled by the activation script: npm needs an enlarged heap to resolve
the dependency graph, and the native install scripts (`node-pty`, `koffi`,
dsh's spawn helper) are explicitly allow-listed.

Launch it through the `dsh` fish function, not the bare npm shim — the
function adds `node --expose-internals`, which HMR requires because dsh's
native internals-probe does not recognize the nixpkgs Node build:

```sh
dsh web                  # web UI on http://127.0.0.1:3080
dsh --profile headless "run the tests"
```

Activation also seeds `~/.dsh` (seed-if-absent; dsh writes these files too):

- `cordis.patch.yml` — home-level patch layer applying to every profile:
  mounts the keyless mock adapter and defaults the agent to Mistral
  `devstral-medium-latest`
- `settings.yaml` — the `llm-pi-ai` Mistral route referencing
  `MISTRAL_API_KEY`
- `mock-llm.mjs` — a scripted offline model ("Mock (keyless)" in the model
  picker) that exercises the full agent loop with zero API keys

The Mistral key resolves from `$MISTRAL_API_KEY` (sops secret
`mistral/api_key`, exported by fish when non-empty) or from
`~/.dsh/.credentials.yaml` written by the web UI's Models page. The committed
placeholder is empty; add a real key with
`sops home/secrets/secrets.enc.yaml`.

### Platform-Specific Features

The configuration automatically detects your platform and adapts:

- **NixOS**: Handles Nix store paths and NixOS-specific filesystem layout
- **Traditional Linux**: Uses standard paths like `/bin/bash` for compatibility  
- **WSL**: Adds Windows VS Code integration, cross-platform file access
- **macOS**: Sets Homebrew prefix, uses macOS-specific paths, provides font installation instructions
- **Environment Variables**: `SYSTEM_TYPE`, `IS_NIXOS`, `IS_WSL` for platform detection

## 🔐 Secrets Management

This configuration uses [sops-nix](https://github.com/Mic92/sops-nix) for secure secrets management. Works identically on all platforms (Linux, WSL, macOS).

### For New Users

1. **Generate your age key**:
   ```bash
   mkdir -p ~/.config/sops/age
   age-keygen -o ~/.config/sops/age/keys.txt
   ```

2. **Get your public key**:
   ```bash
   age-keygen -y ~/.config/sops/age/keys.txt
   ```

3. **Create your secrets file**:
   ```bash
   # Copy the example and edit with your values
   cp home/secrets/secrets.yaml.example home/secrets/secrets.yaml
   
   # Encrypt with your age key
   sops -e -a $(age-keygen -y ~/.config/sops/age/keys.txt) home/secrets/secrets.yaml > home/secrets/secrets.enc.yaml
   ```

4. **Update the flake**: Replace the age recipient in `home/secrets/secrets.enc.yaml` with your public key.

### Secrets Structure

```yaml
# home/secrets/secrets.yaml (unencrypted template)
github:
  name: "Your Name"
  email: "your.email@example.com"
  token: "ghp_your_github_token"
  mcp_token: "ghp_your_github_mcp_token"
```

### GitHub Tokens

The two GitHub tokens are separate secrets with different consumers. Neither is a substitute for the other.

| Secret | Consumed by | Notes |
|--------|-------------|-------|
| `github/token` | An activation script writes it to `~/.git-credentials` | Only reached when no other helper claims `github.com` first. If `gh auth setup-git` has run, gh's URL-scoped helper in `~/.gitconfig` takes precedence and this value goes unused. |
| `github/mcp_token` | Exported as `GITHUB_PERSONAL_ACCESS_TOKEN` in every interactive fish shell | Read by tools following that naming convention: MCP servers that authenticate to GitHub with a bearer header. |

Notes on the exported variable:

- It is set only when the secret exists, is readable, and is non-empty. If any of those fails the variable stays unset, which surfaces as a `401` rather than the `400` an empty bearer token produces.
- `gh` does not read it. The CLI honors `GH_TOKEN` and `GITHUB_TOKEN`, so exporting this cannot disturb gh's stored credential or git operations that authenticate through gh's helper.
- Suggested scopes for `mcp_token`: `repo` and `read:org` cover repository, issue, pull request, and Actions **read** access. Add `workflow` only if a tool needs to modify workflow files, remembering that anything running as you can read the variable. Organizations using SAML SSO require the token to be authorized for the organization separately from creating it.

## 🏠 Host-Specific Customization

You can add packages and configurations that only apply to specific machines without affecting other hosts that share this dotfiles repository.

### Automatic Host Detection

The configuration in `home/hosts/default.nix` automatically detects your hostname and conditionally applies settings:

```nix
{ config, pkgs, lib, ... }:

let
  # Automatically detect hostname
  hostnameFile = pkgs.runCommand "hostname" {} ''
    ${pkgs.hostname}/bin/hostname | cut -d. -f1 > $out
  '';
  hostname = builtins.readFile hostnameFile;
  isCxGawd = lib.strings.hasPrefix "CxGawd" hostname;
in
{
  # Host-specific packages
  home.packages = lib.optionals isCxGawd [
    pkgs.bazelisk  # Only installed on CxGawd host
  ];
}
```

To rebuild with host-specific settings, just use the normal rebuild command:
```bash
# Intel Mac:
home-manager switch --flake .#$(whoami)@x86_64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# Apple Silicon Mac:
home-manager switch --flake .#$(whoami)@aarch64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# x86_64 Linux:
home-manager switch --flake .#$(whoami)@x86_64-linux --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# ARM64 Linux:
home-manager switch --flake .#$(whoami)@aarch64-linux --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# Or use the hm-rebuild alias which handles architecture automatically
hm-rebuild
```

The hostname is automatically detected during the build process, so packages will only be installed on the appropriate hosts.

### Method 2: Host-Specific Files

Create a file named after your hostname in `home/hosts/`:
```bash
# Example: home/hosts/MyHost.nix
{ config, pkgs, ... }:
{
  home.packages = with pkgs; [
    # Packages only for MyHost
  ];
}
```

### Adding Host-Specific Packages

To add packages only to your current machine:

1. Edit `home/hosts/default.nix`
2. Add a condition for your hostname:
   ```nix
   let
     hostnameFile = pkgs.runCommand "hostname" {} ''
       ${pkgs.hostname}/bin/hostname | cut -d. -f1 > $out
     '';
     hostname = builtins.readFile hostnameFile;
     isMyHost = lib.strings.hasPrefix "MyHostName" hostname;
   in
   {
     home.packages = lib.optionals isMyHost [
       pkgs.package-name
     ];
   }
   ```
3. Rebuild with: `home-manager switch --flake .#$(whoami)@<system-architecture> --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file`

   Where `<system-architecture>` is one of: `x86_64-darwin`, `aarch64-darwin`, `x86_64-linux`, or `aarch64-linux`

## 📋 Available Commands

### Home Manager

```bash
# Switch to new configuration (MUST specify system):
# Intel Mac:
home-manager switch --flake .#$(whoami)@x86_64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# Apple Silicon Mac:
home-manager switch --flake .#$(whoami)@aarch64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# x86_64 Linux:
home-manager switch --flake .#$(whoami)@x86_64-linux --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# ARM64 Linux:
home-manager switch --flake .#$(whoami)@aarch64-linux --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# Quick rebuild (aliased as 'hm-rebuild' in fish) - Works on all platforms
# Automatically uses your current username and system architecture
hm-rebuild
```

### Conflicting Files

When Home Manager needs to manage a file that already exists and isn't one of
its own links (for example a hand-written `~/.bashrc`), it would normally stop
with `Existing file '...' would be clobbered`. Instead, `scripts/hm-backup`
moves the existing file to `<file>.hm-backup-<timestamp>` and activation
continues. Every backup gets a unique name, so a later conflict on the same
file never fails or overwrites an older backup.

- **NixOS (WSL) and macOS**: set as `home-manager.backupCommand` in
  `flake.nix`, so `nixos-rebuild` and `darwin-rebuild` back up automatically.
- **Standalone Home Manager (Linux)**: `hm-rebuild` and
  `scripts/bootstrap-arch-runner.sh` pass `-B ~/dotfiles/scripts/hm-backup`.
  When running `home-manager switch` by hand, add the same flag:
  ```bash
  home-manager switch -B ~/dotfiles/scripts/hm-backup --flake .#$(whoami)@x86_64-linux --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
  ```

Activation prints `Backed up '<file>' to '<backup>'` for each one. Compare a
backup with the managed version and delete it once nothing in it is needed:
```bash
find ~ -name '*.hm-backup-*' -not -path '*/.cache/*' 2>/dev/null
```

### System-Specific Commands

```bash
# Use specific system configuration (replace 'username' with your actual username)
home-manager switch --flake .#username@x86_64-darwin  --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file  # macOS Intel
home-manager switch --flake .#username@aarch64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file  # macOS Apple Silicon
home-manager switch --flake .#username@x86_64-linux   --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file  # Linux x64
home-manager switch --flake .#username@aarch64-linux  --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file  # Linux ARM
```

### NixOS (WSL)

```bash
# Rebuild NixOS configuration
nixos-rebuild switch --sudo --flake .#wsl --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
```
`--sudo` builds as your user and only activates as root. Running the whole
command under `sudo` instead makes Nix write root-owned objects into the
repository's `.git`, after which `git fetch` fails with `insufficient permission
for adding an object to repository database`.

### macOS (nix-darwin)

```bash
# Rebuild the nix-darwin system (includes Home Manager)
sudo darwin-rebuild switch --flake ~/dotfiles#aarch64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file  # Apple Silicon
sudo darwin-rebuild switch --flake ~/dotfiles#x86_64-darwin  --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file  # Intel
```
The configs are named by architecture rather than hostname, so the `#<system>`
target is required. nix-darwin only activates as root, hence `sudo`. The
`hm-rebuild` alias runs the right command for the current Mac.

#### Login shell

nix-darwin only changes the login shell (to fish) for users it manages, and
managing a user requires its numeric uid. Keep the uid in your local
`user-config.nix`, not in the repo:

1. Get your uid: `id -u` (usually `501` for the first account on a Mac).
2. Set it in `user-config.nix`: `uid = 501;`
3. Rebuild with `darwin-rebuild switch` (above), then open a new terminal
   window. `echo $SHELL` should print `/run/current-system/sw/bin/fish`.

With `uid = null` (the default) nix-darwin leaves the account alone and macOS
keeps its default shell (zsh). If the uid doesn't match the account,
activation prints `existing user ... has unexpected uid` and skips the change.

The prompt uses Nerd Font glyphs, so set your terminal's font to a Nerd Font
(see the note printed during activation for Homebrew casks).

## ⚙️ User Configuration

Your `~/.config/dotfiles/user-config.nix` contains all user-specific settings.
Only `user-config.nix.template` is maintained in Git; copy new options from it
into your local file as needed. Keep a separate backup of your local settings.

The configuration input is copied into the Nix store, which is normally readable
by other local users. Keep this directory limited to configuration files; store
credentials in the existing sops setup, not here.

### Validation and optional settings

Before evaluating a user configuration, the flake reports all missing or invalid
fields together. It does not fill required fields from the template or modify
your file. Syntax errors in the Nix file must be fixed before field validation
can run.

- Required everywhere: `username`, `homeDirectory` (an absolute path string),
  `stateVersion`, `git.name`, and `git.email`. All must be non-empty strings.
- `system` is required for NixOS and optional for standalone Home Manager and
  nix-darwin. When supplied, it must be one of the four supported architectures
  listed above; the selected configuration still determines which platform builds.
- `uid` defaults to `null`; an explicit value must be a non-negative integer.
- `windowsUsername` defaults to `""`. This skips the configured Windows user
  path; the `code` function still tries its other Windows installation paths.

For example, a file containing only `username` produces one error listing
`homeDirectory`, `stateVersion`, `git.name`, and `git.email`, plus `system` when
building NixOS. Fix the listed fields and rerun your rebuild command. No new
configuration is activated when validation fails.

Run the validator's regression tests with:

```bash
python3 -m unittest discover -s tests -v
```

### Migrating an existing checkout

Before pulling the change that removes the old tracked file, preserve your
customized configuration outside the repository:

```bash
mkdir -p "$HOME/.config/dotfiles"
# Refuses to overwrite an existing external configuration; compare manually if it exists.
(set -C; cat user-config.nix > "$HOME/.config/dotfiles/user-config.nix")
cmp user-config.nix "$HOME/.config/dotfiles/user-config.nix"
```

Continue only after the copy succeeds and you have verified your settings.
Clear any old local Git flags:

```bash
git update-index --no-assume-unchanged --no-skip-worktree user-config.nix
```

If Git blocks the pull because the old tracked file has local edits, after
verifying the external copy, run `git restore -- user-config.nix` and pull again.
The migration removes the old tracked file. No Git index flags are needed for
the external configuration. Do not copy your settings back into the checkout.
Existing shells keep the old `hm-rebuild` until you rebuild with the explicit
flags below and start a new shell.

### Settings

```nix
{
  # User settings
  username = "your-username";
  homeDirectory = "/home/your-username";
  uid = null; # macOS only: `id -u`, lets nix-darwin set your login shell to fish
  
  # Git settings (overridden by sops secrets if configured)
  git = {
    name = "Your Full Name";
    email = "your.email@example.com";
  };
  
  # Platform-specific paths
  windowsUsername = ""; # Optional Windows username for WSL VS Code integration
  
  # System settings
  system = "x86_64-linux"; # Required for NixOS; optional otherwise
  stateVersion = "24.11"; # Home Manager state version
}
```

This approach makes the dotfiles completely generic while allowing easy customization.

## 🔄 Updating

```bash
# Update flake inputs
nix flake update

# Apply updates (MUST specify system):
# Intel Mac:
home-manager switch --flake .#$(whoami)@x86_64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# Apple Silicon Mac:
home-manager switch --flake .#$(whoami)@aarch64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file

# x86_64 Linux:
home-manager switch --flake .#$(whoami)@x86_64-linux --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
```

### Automated maintenance (GitHub Actions)

- **`.github/workflows/build.yml`** — on every PR and every push to `main`
  (except changes that only touch Markdown or `docs/`). Builds every
  configuration on a native runner against the committed lock:

  | Runner | Builds |
  |---|---|
  | `ubuntu-latest` | `homeConfigurations."*@x86_64-linux"`, `nixosConfigurations.wsl` |
  | `ubuntu-24.04-arm` | `homeConfigurations."*@aarch64-linux"` |
  | `macos-latest` | `darwinConfigurations.aarch64-darwin` |
  | `macos-15-intel` | `darwinConfigurations.x86_64-darwin` |

  The Macs are checked through `darwinConfigurations` (nix-darwin plus Home
  Manager), since that's what `darwin-rebuild` applies. `macos-15-intel` is
  GitHub's last Intel macOS runner, available until macOS 15 is retired (fall
  2027); after that the Intel Mac can only be checked by hand
  (`darwin-rebuild build --flake .#x86_64-darwin --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file`).

Two scheduled workflows keep the repo from going stale:

- **`.github/workflows/update-flake.yml`** — weekly (Mondays 09:00 UTC). Runs
  `nix flake update`, builds every configuration against the new lock with
  `build.yml`, and opens a PR labeled `dependencies` only if all of them
  build. This keeps *versions* current (including Nix itself, which ships via
  `nixpkgs`). A PR that changes either workflow also gets a test run of this
  one, which builds everything but doesn't open the update PR.
- **`.github/workflows/audit-tools.yml`** — monthly (1st, 10:00 UTC). Checks
  each externally-sourced tool (flake inputs, npm packages, pinned `fetchurl`
  binaries) for **deprecation or supersession** — the kind of staleness
  `nix flake update` can't detect (e.g. a tool being replaced by a different
  one, as Gemini CLI was by Antigravity CLI). Authoritative signals (npm
  deprecation, GitHub repo archival, release-tag drift) are gathered
  deterministically with the built-in `GITHUB_TOKEN`; **GitHub Copilot** (via
  the Copilot CLI + `actions/ai-inference@v3`) writes the summary and judges
  supersession. Opens/updates a single issue labeled `tool-audit` when action is
  needed, and closes it when clean.
  - **No secret required.** The Copilot layer authenticates with the built-in
    `GITHUB_TOKEN` via the `copilot-requests: write` permission (the free GitHub
    Models endpoint was retired 2026-07-30). **Prerequisite:** the account/org
    that provides your Copilot seat must have the **Copilot CLI policy enabled**
    ("Allow use of Copilot CLI"). If it isn't, the Copilot step fails gracefully
    and the issue falls back to the deterministic findings.

## 🛠️ Customization

### Adding Packages

Edit `home/platforms.nix` to add packages:

```nix
home.packages = with pkgs; [
  # Your additional packages
  firefox
  discord
];
```

### Platform-Specific Packages

```nix
# In home/platforms.nix
++ lib.optionals isDarwin [
  # macOS-specific packages
]
++ lib.optionals isLinux [
  # Linux-specific packages
]
```

### Modifying Shell Configuration

Edit `home/programs.nix` to customize fish shell, git, or other programs.

## 🎨 Fonts on macOS

Due to fontconfig dependencies that are Linux-specific, Nerd Fonts need to be installed separately on macOS:

### Via Homebrew (Recommended):
```bash
brew tap homebrew/cask-fonts
brew install --cask font-0xproto-nerd-font
brew install --cask font-droid-sans-mono-nerd-font
brew install --cask font-fira-code-nerd-font
brew install --cask font-jetbrains-mono-nerd-font
brew install --cask font-hack-nerd-font
```

### Manual Installation:
Download fonts from [Nerd Fonts Downloads](https://www.nerdfonts.com/font-downloads) and install them by double-clicking the `.ttf` files.

## 🐛 Troubleshooting

### Common Issues

1. **Secrets not decrypting**: Ensure your age key is in `~/.config/sops/age/keys.txt`
2. **VS Code not in PATH**: Check platform detection with `echo $SYSTEM_TYPE`
3. **Permission errors**: Ensure Nix has proper permissions for your user
4. **`code` command not found in Fish shell**: The configuration includes a portable `code` function that works on all platforms. If it still doesn't work:
   ```bash
   mkdir -p ~/.config/fish/functions
   echo 'function code
       "/mnt/c/Users/YOUR_USERNAME/AppData/Local/Programs/Microsoft VS Code/bin/code" $argv
   end' > ~/.config/fish/functions/code.fish
   ```
   Replace `YOUR_USERNAME` with your Windows username. This manually overrides the built-in function.

5. **VS Code Remote-WSL fails on NixOS** with error "Could not start dynamically linked executable": This occurs because VS Code's node binary cannot find required shared libraries on NixOS. To fix:
   
   a. Create the `server-env-setup` script that VS Code will run automatically:
   ```bash
   # Copy the server-env-setup script from sonowz/vscode-remote-wsl-nixos
   curl -o ~/.vscode-server/server-env-setup https://raw.githubusercontent.com/sonowz/vscode-remote-wsl-nixos/master/server-env-setup
   ```
   
   b. If you still get "libstdc++.so.6: cannot open shared object file", manually patch the node binary:
   ```bash
   # Patch the VS Code server node binary with correct library paths  
   nix shell nixpkgs#patchelf nixpkgs#stdenv.cc -c patchelf --set-rpath "$(nix eval --raw nixpkgs#stdenv.cc.cc.lib)/lib/" ~/.vscode-server/bin/*/node
   ```
   
   c. Try `code .` again - it should now work properly.
   
   Note: You may need to repeat step (b) after VS Code updates, as new versions will download fresh unpatched binaries.

### Debug Commands

```bash
# Check platform detection (works on all platforms)
echo "System: $SYSTEM_TYPE, NixOS: $IS_NIXOS, WSL: $IS_WSL"

# View decrypted secrets (for debugging)
sops -d home/secrets/secrets.enc.yaml

# Check flake evaluation
nix flake check --override-input user-config "path:$HOME/.config/dotfiles" --no-write-lock-file
```

## 📄 License

This configuration is open source and available under the [MIT License](LICENSE).

## 🤝 Contributing

Feel free to fork this repository and adapt it for your own use! If you find improvements or fixes, pull requests are welcome.

## 🙏 Acknowledgments

- [Nix](https://nixos.org/) - Reproducible package management
- [Home Manager](https://github.com/nix-community/home-manager) - Declarative dotfiles management
- [sops-nix](https://github.com/Mic92/sops-nix) - Secrets management for Nix
- [Starship](https://starship.rs/) - Cross-shell prompt
- [Fish Shell](https://fishshell.com/) - Friendly interactive shell

---

**Made with ❤️ and Nix**
