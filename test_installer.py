"""Isolated Windows integration tests for the actual release ZIP."""
from pathlib import Path
import os
import subprocess
import sys
import tempfile
from zipfile import ZipFile
from package import ROOT, RELEASE, PAYLOAD

zip_path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / f"Leonida-Properties-{RELEASE}.zip"


def invoke(action, path=None, ok=True, stdin=None):
    cmd = ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass",
           "-File", str(pkg / "Instalar.ps1"), "-Action", action]
    if path:
        cmd.extend(["-Path", str(path)])
    run = subprocess.run(cmd, input=stdin, env=env, capture_output=True)
    response = (run.stdout + run.stderr).decode("utf-8", errors="replace")
    if (run.returncode == 0) != ok:
        raise AssertionError(response)
    return response


def write(path, content=b"test"):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(content)


def runner(path, linux=False):
    write(path / ("libvise_core.so" if linux else "vise_core.dll"))
    write(path / ("plugins/libvise-luau.so" if linux else "plugins/vise-luau.asi"))


def snapshot(path):
    return {f.relative_to(path): f.read_bytes() for f in path.rglob("*") if f.is_file()}


with tempfile.TemporaryDirectory() as work:
    work = Path(work)
    pkg = work / "ZIP extraído"
    with ZipFile(zip_path) as z:
        z.extractall(pkg)
    env = dict(os.environ, LOCALAPPDATA=str(work), APPDATA=str(work))
    port = work / "Suspect/versions/v2.3.0"
    scripts = port / "scripts"
    runner(port)
    write(scripts / "lib/other.luau")
    write(scripts / ".data/rent_mod.json", b"save")
    write(scripts / "rent_mod.luau", b"old version")
    initial = snapshot(scripts)
    assert "v2.3.0" in invoke("List")
    invoke("Check", scripts)
    assert snapshot(scripts) == initial and not (port / ".Leonida-Properties").exists()
    invoke("Menu", stdin=b"1\r\n2\r\n")
    for rel in PAYLOAD:
        assert (scripts / rel).read_bytes() == (pkg / "scripts" / rel).read_bytes()
    invoke("Install", scripts)
    assert len(list((port / ".Leonida-Properties").glob("*/state.json"))) == 1
    write(scripts / "rent/icon.png", b"custom")
    invoke("Restore", port, False)
    assert (scripts / "rent/icon.png").read_bytes() == b"custom"
    write(scripts / "rent/icon.png", (pkg / "scripts/rent/icon.png").read_bytes())
    invoke("Restore", port)
    assert snapshot(scripts) == initial
    invoke("Restore", port, False)
    print("OK discovery, dry run, menu, update, re-install, drift, restore, user files")

    for name in ("portable [1]", "hook/VISE-Hook", "linux"):
        target = work / name
        runner(target, name == "linux")
        invoke("Install", target.parent if "hook" in name else target)
        assert len(snapshot(target / "scripts")) == 6
        invoke("Restore", target / "scripts")
        assert not snapshot(target / "scripts")
    print("OK portable, hook directory, Linux file layout, clean removal")

    bad = work / "Suspect/native"
    write(bad / "suspect-native.exe")
    invoke("Install", bad, False)
    assert not (bad / "scripts").exists()
    runner(bad)
    write(bad / "vise.ini", b"enable_luau_watch = false")
    invoke("Install", bad, False)
    assert not (bad / "scripts").exists()
    write(bad / "vise.ini", b"enable_luau_watch = true")
    write(bad / "scripts/scripts/rent_mod.luau")
    invoke("Install", bad, False)
    assert not (bad / "scripts/rent_mod.luau").exists()
    # Read-only file late in the copy must roll earlier changes back.
    locked = scripts / "rent/lp03_font.png"
    write(locked)
    locked.chmod(0o444)
    try:
        before = snapshot(scripts)
        invoke("Install", port, False)
        assert snapshot(scripts) == before
    finally:
        locked.chmod(0o666)
    write(pkg / "scripts/lib/rent_phone.luau", b"broken")
    invoke("Install", port, False)
    assert snapshot(scripts) == before
    print("OK missing VISE, disabled Luau, duplicate, rollback, corrupt ZIP")
