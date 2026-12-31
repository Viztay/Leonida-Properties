"""Build the portable ZIP from the flat GitHub checkout. Python 3.10+."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent
RELEASE = "0.7.0"
ARCHIVE = ROOT.parent / f"Leonida-Properties-{RELEASE}.zip"
PAYLOAD = ("rent_mod.luau", "lib/rent_phone.luau", "lib/rent_streets.luau",
           "lib/rent_gangs.luau", "lib/rent_locale.luau", "lib/rent_portfolio.luau", "rent/icon.png", "rent/lp03_font.png")
FILES = ("Launcher.ps1", "Launcher.xaml", "Languages.json",
         "Instalar.ps1", "Instalar.cmd", "LEEME.txt", "README.md", "LICENSE",
         "AVISOS.txt", "Launcher.png", "Movil.png")


def build(dest):
    manifest = []
    with ZipFile(dest, "w", ZIP_DEFLATED, compresslevel=9) as archive:
        for path in (*FILES, *("scripts/" + name for name in PAYLOAD)):
            source = ROOT / Path(path).name
            content = source.read_bytes()
            # Keep stable line endings regardless of git autocrlf.
            if source.name in ("rent_mod.luau", "rent_phone.luau"):
                content = content.replace(b"\r\n", b"\n")
            elif source.suffix in (".cmd", ".luau"):
                content = content.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")
            archive.writestr(path, content)
            manifest.append(f"{sha256(content).hexdigest()}  {path}\n")
        archive.writestr("SHA256SUMS.txt", "".join(manifest))
    with ZipFile(dest) as archive:
        assert archive.testzip() is None
        for line in archive.read("SHA256SUMS.txt").decode().splitlines():
            digest, name = line.split("  ", 1)
            assert sha256(archive.read(name)).hexdigest() == digest
    print(sha256(dest.read_bytes()).hexdigest(), dest.name)


if __name__ == "__main__":
    build(ARCHIVE)
