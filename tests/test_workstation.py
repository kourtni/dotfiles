import platform
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts/bootstrap-arch-workstation.sh"


class WorkstationTests(unittest.TestCase):
    def run_script(self, *args):
        return subprocess.run(["bash", str(SCRIPT), *args], cwd=ROOT.parent,
                              capture_output=True, text=True, timeout=5)

    def test_default_is_plan(self):
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, self.run_script("--plan").stdout)
        packages = (ROOT / "arch/workstation/packages.txt").read_text().splitlines()
        self.assertEqual(packages, sorted(set(packages)))
        for package in packages:
            self.assertRegex(package, r"^[a-z0-9][a-z0-9+.-]*$")
            self.assertIn(package, result.stdout.splitlines())
        self.assertTrue({"nix", "hyprland", "kitty", "waybar", "wofi", "podman"} <= set(packages))
        self.assertFalse({"linux", "linux-lts", "github-runner", "grub"} & set(packages))

    def test_invalid_arguments(self):
        for args in [("--install",), ("--packages", "--activate")]:
            self.assertNotEqual(self.run_script(*args).returncode, 0)

    @unittest.skipUnless(platform.system() == "Darwin", "macOS guard")
    def test_refuses_mac(self):
        for stage in ("--packages", "--activate"):
            result = self.run_script(stage)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Requires installed", result.stderr)
