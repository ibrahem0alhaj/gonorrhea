"""Rebuild the selected cast member with the project's Blender exporter."""
from pathlib import Path


def build(kit):
    import os
    import shutil
    import subprocess

    source = Path(__file__).resolve().parent
    blender = os.getenv("BLENDER") or shutil.which("blender")
    if not blender and os.name == "nt":
        default = Path(os.environ["ProgramFiles"]) / "Blender Foundation/Blender 5.3/blender.exe"
        if default.is_file():
            blender = default
    if not blender:
        raise SystemExit("Set BLENDER to your Blender executable or add it to PATH.")
    subprocess.run([
        blender, "--background", "--factory-startup", "--disable-autoexec", source / f"{kit}.blend",
        "--python-exit-code", "1", "--python", source / "export_cast.py",
    ], check=True, stdin=subprocess.DEVNULL)
