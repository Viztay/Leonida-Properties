"""Isolated Windows integration tests for the actual release ZIP."""
from pathlib import Path
import os
import subprocess
import sys
import tempfile
from zipfile import ZipFile
from package import ARCHIVE, PAYLOAD

zip_path = Path(sys.argv[1]) if len(sys.argv) > 1 else ARCHIVE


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
    env = dict(os.environ, LOCALAPPDATA=str(work), APPDATA=str(work), SUSPECT_HOME="", VICTORY_SUSPECT_HOME="")
    port = work / "Suspect/versions/v2.3.0"
    scripts = port / "scripts"
    runner(port)
    write(scripts / "lib/other.luau")
    write(scripts / ".data/rent_mod.json", b"save")
    write(scripts / "rent_mod.luau", b"old version")
    initial = snapshot(scripts)
    managed = port / ".Leonida-Mando-Multi/manifest.json"
    write(managed, b"{}")
    assert "Leonida Mando" in invoke("Install", scripts, False)
    assert snapshot(scripts) == initial
    managed.unlink()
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

    old_home = work / "custom" / "Suspect"
    legacy = old_home / "versions" / "v2.4.0"
    write(legacy / "victory-suspect.exe")
    env["SUSPECT_HOME"] = str(old_home)
    listing = invoke("List")
    assert str(legacy) in listing and "Suspect 2.x 2.4.0" in listing
    assert not (legacy / "scripts").exists()
    env["SUSPECT_HOME"] = ""
    print("OK legacy Suspect v2.4.0 in custom home")

    for name in ("portable [1]", "hook/VISE-Hook", "linux"):
        target = work / name
        runner(target, name == "linux")
        invoke("Install", target.parent if "hook" in name else target)
        assert len(snapshot(target / "scripts")) == len(PAYLOAD)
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
    classic = work / "Suspect/versions/v3.1.0"
    runner(classic)
    write(classic / "suspect-classic.exe")
    write(classic / "vise-bundle.json", b'{"version":"1.2.2"}')
    newest = work / "Suspect/versions/v3.10.0"
    write(newest / "suspect-classic.exe")
    listing = invoke("List")
    assert str(classic) in listing and "Classic 3.1.0  /  VISE 1.2.2" in listing
    assert "Classic 3.10.0 (" in listing and "Falta VISE o Luau" in listing
    assert invoke("Menu", stdin=b"R\r\n0\r\n").count("Classic 3.10.0") == 2
    assert not (newest / "scripts").exists()
    invoke("Install", classic)
    assert len(snapshot(classic / "scripts")) == len(PAYLOAD)
    evidence = (b"[INFO] Rent: LP04 Leonida Properties 0.7.3+mando loaded: 511 properties\n"
                b"[INFO] Rent: LP050 banco=BuckMe saldo=true efectivo=false\n"
                b"[INFO] Rent: LP04 icono registrado id=17\n")
    write(classic / "vise.log", evidence)
    report = invoke("Check", classic)
    assert "Banco (BuckMe) OK" in report and "Efectivo sin lectura" in report
    assert "Icono de Propiedades registrado" in report
    subprocess.run(["powershell.exe", "-NoProfile", "-STA", "-ExecutionPolicy", "Bypass",
                    "-File", str(Path(__file__).with_name("test_launcher.ps1")),
                    str(pkg), str(classic)], env=env, check=True, timeout=40)
    assert not (work / "Leonida-Properties/launcher.json").exists()
    write(classic / "scripts/VCRB_English.luau", b"-- VCRB")
    assert "Real Badges detectado" in invoke("Check", classic)
    write(classic / "scripts/otro.luau", b"-- Leonida Properties 0.4.0")
    assert "Posible copia" in invoke("Install", classic, False)
    assert "LP 0.7.3" in invoke("List")
    (classic / "scripts/otro.luau").unlink()
    write(classic / "vise.log", evidence + b"[INFO] vise_core bootstrap started\n")
    assert "Banco (BuckMe) OK" not in invoke("Check", classic)
    invoke("Restore", classic)
    assert (classic / "scripts/VCRB_English.luau").read_bytes() == b"-- VCRB"
    print("OK updates by local version, rescan, log reset, Real Badges, duplicate prevention")

    outer = work / "VIctorySuspect/native"
    inner = outer / "native"
    write(outer / "suspect-native.exe")
    write(inner / "suspect_native.dll")
    runner(inner)
    assert str(inner) in invoke("List")
    invoke("Install", outer / "suspect-native.exe")
    assert len(snapshot(inner / "scripts")) == len(PAYLOAD) and not (outer / "scripts").exists()
    invoke("Restore", outer)
    runner(outer)
    write(outer / "xinput1_4.dll")
    invoke("Install", outer)
    assert len(snapshot(outer / "scripts")) == len(PAYLOAD) and not snapshot(inner / "scripts")
    write(inner / "xinput1_4.dll")
    assert str(inner) in invoke("List")
    invoke("Install", outer)
    assert len(snapshot(inner / "scripts")) == len(PAYLOAD)
    invoke("Restore", outer / "scripts")
    assert not snapshot(outer / "scripts") and len(snapshot(inner / "scripts")) == len(PAYLOAD)
    invoke("Restore", inner)
    print("OK Classic 3.1, Native 3.2, nested VISE, loader priority, explicit restore")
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
