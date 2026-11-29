"""Entry point of the packaged Windows build (PyInstaller): iDesktop.exe and iDesktop-cli.exe.

From source, iDesktop runs its helper processes as `python -m <module> ...` (device._python()).
The packaged build has no python.exe, so iDesktop-cli.exe (the console twin of iDesktop.exe, like
python.exe is to pythonw.exe) takes its place and understands the same arguments:

    iDesktop.exe [--classic]                     the app
    iDesktop-cli.exe -m pymobiledevice3 ...      the pymobiledevice3 CLI
    iDesktop-cli.exe -m idesktop.native ...      the HD stream / helper process
    iDesktop-cli.exe <script.py> ...             run a script (CI runs tools/smoke_test.py this way)
"""
import multiprocessing
import runpy
import sys


def _app() -> None:
    from idesktop.app import main
    main()


def _native() -> None:
    from idesktop.native import main
    main()


def _pymobiledevice3() -> None:
    from pymobiledevice3.__main__ import main
    sys.exit(main())


MODULES = {"idesktop": _app, "idesktop.app": _app, "idesktop.native": _native, "pymobiledevice3": _pymobiledevice3}


def main() -> None:
    multiprocessing.freeze_support()
    args = sys.argv[1:]
    if len(args) >= 2 and args[0] == "-m":
        mod, rest = args[1], args[2:]
        sys.argv = [sys.argv[0], *rest]
        if mod in MODULES:
            return MODULES[mod]()
        runpy.run_module(mod, run_name="__main__", alter_sys=True)
        return
    if args and args[0].lower().endswith(".py"):
        sys.argv = args
        runpy.run_path(args[0], run_name="__main__")
        return
    _app()


if __name__ == "__main__":
    main()
