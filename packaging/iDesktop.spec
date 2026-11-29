# PyInstaller spec for the packaged Windows build (no Python needed on the user's PC).
# Build it with packaging\build.ps1, which also makes the portable zip and the installer.
#
# Output: dist\iDesktop\ with
#   iDesktop.exe      the app (no console window; Start Menu / desktop shortcuts point here)
#   iDesktop-cli.exe  its console twin, run hidden by the app for its helper processes in place of
#                     python.exe (see packaging/entry.py and device._python())
#   _internal\        the bundled Python runtime and packages, shared by both
import os
import re
import sys
from pathlib import Path

from PyInstaller.utils.hooks import collect_all, collect_submodules, copy_metadata

ROOT = Path(SPECPATH).resolve().parent
sys.path.insert(0, str(ROOT))
from idesktop import __version__  # noqa: E402

VERSION = os.environ.get("IDESKTOP_VERSION") or __version__

datas, binaries, hiddenimports = [], [], []
# pymobiledevice3 imports its CLI groups by name, reads its viewer page and other files with
# importlib.resources, its tunnel packages ship native libraries (wintun.dll), and pykdebugparser
# (imported by `developer`) reads trace.codes when imported: take them whole.
for pkg in ("pymobiledevice3", "pytun_pmd3", "pmd_pytcp", "pykdebugparser", "developer_disk_image", "ipsw_parser",
            "pyimg4"):
    try:
        d, b, h = collect_all(pkg)
    except Exception as e:  # not installed on this platform / version
        print(f"iDesktop.spec: skipping {pkg}: {e}")
        continue
    datas += d
    binaries += b
    hiddenimports += h
for dist in ("apple_compress", "readchar"):  # read through importlib.metadata
    try:
        datas += copy_metadata(dist)
    except Exception:
        pass
hiddenimports += collect_submodules("idesktop") + ["tkinter", "PIL.ImageTk"]

a = Analysis(
    [str(ROOT / "packaging" / "entry.py")],
    pathex=[str(ROOT)],
    binaries=binaries,
    datas=datas,
    hiddenimports=hiddenimports,
    # jedi (+parso): only IPython's optional tab completion, ~30 MB.
    excludes=["pytest", "_pytest", "setuptools", "pip", "jedi", "parso"],
    noarchive=False,
)
pyz = PYZ(a.pure)

# UTF-8 mode: the app decodes its helpers' output as UTF-8 (iPhone names often have curly quotes).
options = [("X utf8_mode=1", None, "OPTION")]


def version_resource():
    if sys.platform != "win32":
        return None
    from PyInstaller.utils.win32.versioninfo import (FixedFileInfo, StringFileInfo, StringStruct,
                                                     StringTable, VarFileInfo, VarStruct, VSVersionInfo)
    nums = tuple((list(map(int, re.findall(r"\d+", VERSION)[:4])) + [0, 0, 0, 0])[:4])
    return VSVersionInfo(
        ffi=FixedFileInfo(filevers=nums, prodvers=nums),
        kids=[
            StringFileInfo([StringTable("040904B0", [
                StringStruct("CompanyName", "iDesktop"),
                StringStruct("FileDescription", "iDesktop - your iPhone on your Windows desktop"),
                StringStruct("FileVersion", VERSION),
                StringStruct("InternalName", "iDesktop"),
                StringStruct("LegalCopyright", "GPL-3.0-or-later"),
                StringStruct("OriginalFilename", "iDesktop.exe"),
                StringStruct("ProductName", "iDesktop"),
                StringStruct("ProductVersion", VERSION),
            ])]),
            VarFileInfo([VarStruct("Translation", [0x0409, 1200])]),
        ],
    )


def exe(name, console):
    return EXE(
        pyz,
        a.scripts,
        options,
        exclude_binaries=True,
        name=name,
        console=console,
        icon=str(ROOT / "assets" / "idesktop.ico"),
        version=version_resource(),
        upx=False,
    )


coll = COLLECT(
    exe("iDesktop", console=False),
    exe("iDesktop-cli", console=True),
    a.binaries,
    a.datas,
    upx=False,
    name="iDesktop",
)
