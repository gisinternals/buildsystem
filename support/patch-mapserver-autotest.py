"""Adapt legacy MapServer test helpers to Python 3 and GDAL prerelease names."""
import re
from pathlib import Path


def patch(path, transform):
    original = path.read_bytes()
    updated = transform(original.decode("utf-8")).encode("utf-8")
    if updated != original:
        path.write_bytes(updated)


def normalize_version(source):
    # The legacy helper removes "dev" but leaves "0beta2" for int() to parse.
    # Limit the replacement to the GDAL release suffix in that helper.
    pattern = (
        r'    if gdal_version.startswith\("GDAL "\):\r?\n'
        r'        gdal_version = gdal_version\[len\("GDAL "\) :\]\r?\n'
        r'        dev_pos = gdal_version.find\("dev"\)[^\n]*\n'
        r'(?:        [^\n]*\n)+?    return None'
    )
    newline = "\r\n" if "\r\n" in source else "\n"
    replacement = newline.join([
        "    import re",
        r'    match = re.match(r"GDAL (\d+\.\d+(?:\.\d+)?)", gdal_version)',
        "    return match.group(1) if match else None",
    ])
    return re.sub(pattern, lambda _: replacement, source)


def use_python3_urllib(source):
    # urllib.error and urllib.request are native to Python 3.
    pattern = r"(?m)^(?:from future\.standard_library import install_aliases|install_aliases\(\))\r?\n"
    return re.sub(pattern, "", source)


if __name__ == "__main__":
    patch(Path("pymod/mstestlib.py"), normalize_version)
    patch(Path("pymod/xmlvalidate.py"), use_python3_urllib)
