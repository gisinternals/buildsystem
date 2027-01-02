"""Package an existing GDAL CMake/SWIG build for one Windows interpreter."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def package(build_dir, destination, interpreter):
    source = build_dir / "swig" / "python"
    # The generated setup.py already contains the CMake include paths. Use it
    # without pyproject.toml, which older setuptools cannot parse.
    with tempfile.TemporaryDirectory(dir=source, prefix="bdist-") as tmp:
        work = Path(tmp)
        for name in ("setup.py", "README.rst"):
            shutil.copy2(source / name, work)
        for name in ("extensions", "osgeo", "gdal-utils"):
            shutil.copytree(source / name, work / name,
                            ignore=shutil.ignore_patterns("*.pyd", "*.egg-info", "__pycache__"))

        # Match the daily MSI matrix. Python 3.10 uses wheel instead of MSI.
        if sys.version_info < (3, 10):
            formats = ["bdist", "--formats=msi,zip"]
            binary = "*.msi"
        else:
            formats = ["bdist_wheel", "bdist", "--formats=zip"]
            binary = "*.whl"
        # Older setuptools detaches redirected stdout when changing its encoding.
        subprocess.check_call(
            [sys.executable, "setup.py", "build_ext",
             "--library-dirs=" + str(build_dir / "install" / "lib")] + formats,
            cwd=tmp, env=dict(os.environ, PYTHONIOENCODING="utf-8"),
        )
        if destination:
            destination.mkdir(parents=True, exist_ok=True)
            for pattern in (binary, "*.zip"):
                files = list((work / "dist").glob(pattern))
                if len(files) != 1:
                    raise RuntimeError(f"Expected one {pattern} for {interpreter}, got {files}")
                artifact = files[0]
                name = artifact.name
                if artifact.suffix == ".zip":
                    name = "{}.{}.zip".format(artifact.stem, interpreter)
                print("Copying", name)
                shutil.copy2(artifact, destination / name)


if __name__ == "__main__":
    os.environ["DISTUTILS_USE_SDK"] = "1"
    os.environ["MSSdk"] = "1"
    package(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else None,
            Path(sys.executable).parent.name)
