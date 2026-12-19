#!/usr/bin/env python3
"""Update every package of this flake that exposes a passthru.updateScript."""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path


def eprint(*args, **kwargs) -> None:
    print(*args, file=sys.stderr, **kwargs)


def realize(store_path: str) -> None:
    """Make sure a store path exists locally.

    ``nix eval`` returns store paths without building them, so the nix-update
    binary referenced by a passthru.updateScript may not be present yet and
    would fail to exec. Realize it from the binary cache (or build it).
    """
    if not isinstance(store_path, str) or not store_path.startswith("/nix/store/"):
        return
    if Path(store_path).exists():
        return
    proc = subprocess.run(
        ["nix-store", "--realise", store_path],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(
            f"could not realize {store_path}: "
            f"{(proc.stderr or proc.stdout).strip()}"
        )


def flake_root() -> Path:
    out = subprocess.run(
        ["git", "rev-parse", "--show-toplevel"],
        capture_output=True,
        text=True,
        check=True,
    )
    return Path(out.stdout.strip())


def current_system() -> str:
    out = subprocess.run(
        ["nix", "eval", "--raw", "--impure", "--expr", "builtins.currentSystem"],
        capture_output=True,
        text=True,
        check=True,
    )
    return out.stdout.strip()


def nix_eval_json(flake: Path, attr: str, apply: str | None = None):
    cmd = ["nix", "eval", "--json", f"{flake}#{attr}"]
    if apply is not None:
        cmd += ["--apply", apply]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        return None
    try:
        return json.loads(result.stdout)
    except json.JSONDecodeError:
        return None


def list_package_names(flake: Path, system: str) -> list[str]:
    names = nix_eval_json(flake, f"packages.{system}", apply="builtins.attrNames")
    return names or []


def get_update_script(flake: Path, system: str, attr: str) -> list[str] | None:
    return nix_eval_json(flake, f"packages.{system}.{attr}.passthru.updateScript")


def run_update(
    flake: Path,
    system: str,
    attr: str,
    extra_cli_args: list[str],
    dry_run: bool,
) -> tuple[str, bool, str]:
    script = get_update_script(flake, system, attr)
    if script is None or (isinstance(script, list) and not script):
        return (attr, False, "no passthru.updateScript, skipped")

    exe: str | None = None
    if isinstance(script, list):
        # The updateScript already is a full command: [exe, *args].
        bin_path, *rest = script
        # Drop the trailing attribute when it matches the flake attribute; it
        # is re-added below so the flake attribute is always used.
        if rest and rest[-1] == attr:
            rest = rest[:-1]
        cmd = [bin_path]
        # This flake has no top-level default.nix, so nix-update needs
        # --flake unless the updateScript already provides it.
        if "--flake" not in rest and "-F" not in rest:
            cmd.append("--flake")
        cmd += [*rest, attr, *extra_cli_args]
        exe = bin_path
    else:
        # A derivation (e.g. writeShellApplication): let nix build and run it.
        cmd = [
            "nix",
            "run",
            f"{flake}#packages.{system}.{attr}.passthru.updateScript",
        ]
        if extra_cli_args:
            cmd += ["--", *extra_cli_args]

    eprint(f" - {attr}: $ {' '.join(cmd)}")
    if dry_run:
        return (attr, True, "dry-run")

    if exe is not None:
        try:
            realize(exe)
        except RuntimeError as e:
            return (attr, False, str(e))

    proc = subprocess.run(cmd, cwd=flake)
    ok = proc.returncode == 0
    return (attr, ok, "updated" if ok else f"failed (exit {proc.returncode})")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "attrs",
        nargs="*",
        help="package attribute names to update (default: every package "
        "exposing a passthru.updateScript)",
    )
    parser.add_argument(
        "-j",
        "--jobs",
        type=int,
        default=1,
        help="number of updates to run concurrently (default: 1, sequential)",
    )
    parser.add_argument(
        "-k",
        "--keep-going",
        action="store_true",
        help="do not stop after the first failure",
    )
    parser.add_argument(
        "-n",
        "--dry-run",
        action="store_true",
        help="print the nix-update commands without running them",
    )
    parser.add_argument(
        "--version",
        dest="version",
        help="forwarded as nix-update --version=VALUE (e.g. skip, stable)",
    )
    parser.add_argument(
        "-s",
        "--skip-prompt",
        action="store_true",
        help="do not prompt for confirmation when updating every package",
    )
    args = parser.parse_args()

    flake = flake_root()
    system = current_system()

    if args.attrs:
        attrs = args.attrs
    else:
        all_names = list_package_names(flake, system)
        attrs = [a for a in all_names if get_update_script(flake, system, a) is not None]
        if not attrs:
            eprint("No packages with a passthru.updateScript found.")
            return 1

        eprint(f"Going to update {len(attrs)} package(s): {', '.join(attrs)}")
        if not args.skip_prompt:
            input("Press Enter to continue, Ctrl-C to abort...")

    extra_cli_args = ["--version", args.version] if args.version else []

    results: list[tuple[str, bool, str]] = []
    failed = False

    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        futures = {
            pool.submit(
                run_update, flake, system, attr, extra_cli_args, args.dry_run
            ): attr
            for attr in attrs
        }
        for future in as_completed(futures):
            attr = futures[future]
            try:
                attr, ok, message = future.result()
            except Exception as e:  # noqa: BLE001 - never let a worker crash us
                ok, message = False, f"unexpected error: {e}"
            results.append((attr, ok, message))
            if not ok:
                failed = True
                if not args.keep_going:
                    for f in futures:
                        f.cancel()
                    break

    eprint()
    eprint("Summary:")
    for attr, ok, message in sorted(results):
        mark = "OK  " if ok else "FAIL"
        eprint(f"  [{mark}] {attr}: {message}")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
