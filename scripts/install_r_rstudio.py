#!/usr/bin/env python3

from __future__ import annotations

import os
import platform
import shutil
import subprocess
import sys
from pathlib import Path


POSIT_DOWNLOAD_URL = "https://posit.co/download/rstudio-desktop/"
CRAN_DOWNLOAD_URL = "https://cran.r-project.org/"


def has_command(name: str) -> bool:
    return shutil.which(name) is not None


def run(cmd: list[str]) -> None:
    print(f"+ {' '.join(cmd)}")
    subprocess.run(cmd, check=True)


def sudo_prefix() -> list[str]:
    if os.name == "nt":
        return []
    if hasattr(os, "geteuid") and os.geteuid() == 0:
        return []
    return ["sudo"]


def install_with_sudo(cmd: list[str]) -> None:
    run([*sudo_prefix(), *cmd])


def open_url(url: str) -> None:
    if platform.system() == "Windows":
        run(["cmd", "/c", "start", "", url])
        return
    opener = "open" if platform.system() == "Darwin" else "xdg-open"
    if has_command(opener):
        run([opener, url])


def is_r_installed() -> bool:
    return has_command("R")


def is_rstudio_installed() -> bool:
    if has_command("rstudio"):
        return True
    if platform.system() == "Darwin":
        return Path("/Applications/RStudio.app").exists()
    if platform.system() == "Windows":
        local_app = Path(os.environ.get("LOCALAPPDATA", "")) / "Programs" / "RStudio" / "RStudio.exe"
        program_files = Path(os.environ.get("ProgramFiles", "")) / "RStudio" / "RStudio.exe"
        return local_app.exists() or program_files.exists()
    return False


def read_os_release() -> dict[str, str]:
    os_release = Path("/etc/os-release")
    if not os_release.exists():
        return {}

    values: dict[str, str] = {}
    for line in os_release.read_text(encoding="utf-8").splitlines():
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key] = value.strip().strip('"')
    return values


def linux_like(targets: set[str], values: dict[str, str]) -> bool:
    ids = {values.get("ID", "")}
    ids.update(values.get("ID_LIKE", "").split())
    return not ids.isdisjoint(targets)


def package_exists_pacman(package: str) -> bool:
    result = subprocess.run(
        ["pacman", "-Si", package],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return result.returncode == 0


def package_exists_apt(package: str) -> bool:
    result = subprocess.run(
        ["apt-cache", "show", package],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return result.returncode == 0


def install_windows() -> None:
    if not has_command("winget"):
        raise RuntimeError("`winget` is required on Windows to install R and RStudio automatically.")

    if not is_r_installed():
        run(
            [
                "winget",
                "install",
                "-e",
                "--id",
                "RProject.R",
                "--accept-package-agreements",
                "--accept-source-agreements",
            ]
        )
    else:
        print("R is already installed.")

    if not is_rstudio_installed():
        run(
            [
                "winget",
                "install",
                "-e",
                "--id",
                "RStudio.RStudio.OpenSource",
                "--accept-package-agreements",
                "--accept-source-agreements",
            ]
        )
    else:
        print("RStudio is already installed.")


def install_macos() -> None:
    if not has_command("brew"):
        raise RuntimeError("Homebrew is required on macOS to install R and RStudio automatically.")

    if not is_r_installed():
        run(["brew", "install", "--cask", "r"])
    else:
        print("R is already installed.")

    if not is_rstudio_installed():
        run(["brew", "install", "--cask", "rstudio"])
    else:
        print("RStudio is already installed.")


def install_arch() -> None:
    if not has_command("pacman"):
        raise RuntimeError("`pacman` is required for Arch-based automatic installation.")

    if not is_r_installed():
        install_with_sudo(["pacman", "-Syu", "--needed", "r"])
    else:
        print("R is already installed.")

    if is_rstudio_installed():
        print("RStudio is already installed.")
        return

    if package_exists_pacman("rstudio-desktop"):
        install_with_sudo(["pacman", "-S", "--needed", "rstudio-desktop"])
        return

    for helper in ("yay", "paru"):
        if has_command(helper):
            run([helper, "-S", "--needed", "--noconfirm", "rstudio-desktop-bin"])
            return

    raise RuntimeError(
        "RStudio auto-install on Arch needs either the official `rstudio-desktop` package "
        "or an AUR helper such as `yay`/`paru` for `rstudio-desktop-bin`."
    )


def install_fedora() -> None:
    if not has_command("dnf"):
        raise RuntimeError("`dnf` is required for Fedora-based automatic installation.")

    if not is_r_installed():
        install_with_sudo(["dnf", "install", "-y", "R"])
    else:
        print("R is already installed.")

    if not is_rstudio_installed():
        install_with_sudo(["dnf", "install", "-y", "rstudio-desktop"])
    else:
        print("RStudio is already installed.")


def install_opensuse() -> None:
    if not has_command("zypper"):
        raise RuntimeError("`zypper` is required for openSUSE automatic installation.")

    if not is_r_installed():
        install_with_sudo(["zypper", "install", "-y", "R-base"])
    else:
        print("R is already installed.")

    if not is_rstudio_installed():
        install_with_sudo(["zypper", "install", "-y", "rstudio-desktop"])
    else:
        print("RStudio is already installed.")


def install_debian() -> None:
    if not has_command("apt-get"):
        raise RuntimeError("`apt-get` is required for Debian/Ubuntu automatic installation.")

    if not is_r_installed():
        install_with_sudo(["apt-get", "update"])
        install_with_sudo(["apt-get", "install", "-y", "r-base"])
    else:
        print("R is already installed.")

    if is_rstudio_installed():
        print("RStudio is already installed.")
        return

    if package_exists_apt("rstudio"):
        install_with_sudo(["apt-get", "install", "-y", "rstudio"])
        return

    raise RuntimeError(
        "No `rstudio` package was found in the configured APT repositories. "
        "Open the official Posit download page and install the matching `.deb` package."
    )


def install_linux() -> None:
    values = read_os_release()

    if linux_like({"arch"}, values):
        install_arch()
        return

    if linux_like({"ubuntu", "debian"}, values):
        install_debian()
        return

    if linux_like({"fedora", "rhel", "centos"}, values):
        install_fedora()
        return

    if linux_like({"suse", "opensuse"}, values):
        install_opensuse()
        return

    raise RuntimeError("Unsupported Linux distribution for automatic R/RStudio installation.")


def main() -> int:
    system = platform.system()

    try:
        if system == "Windows":
            install_windows()
        elif system == "Darwin":
            install_macos()
        elif system == "Linux":
            install_linux()
        else:
            raise RuntimeError(f"Unsupported operating system: {system}")
    except subprocess.CalledProcessError as exc:
        print(f"Installation command failed with exit code {exc.returncode}.", file=sys.stderr)
        return exc.returncode
    except RuntimeError as exc:
        print(str(exc), file=sys.stderr)
        print(f"Official R download: {CRAN_DOWNLOAD_URL}", file=sys.stderr)
        print(f"Official RStudio download: {POSIT_DOWNLOAD_URL}", file=sys.stderr)
        if system in {"Linux", "Darwin", "Windows"}:
            open_url(CRAN_DOWNLOAD_URL)
            open_url(POSIT_DOWNLOAD_URL)
        return 1

    print("R / RStudio installation flow completed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
