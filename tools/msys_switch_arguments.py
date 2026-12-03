"""Pass MSYS paths through response files consumed by native devkitA64 tools."""

from functools import lru_cache
from pathlib import Path
import os
import re
import shlex
import subprocess
import sys
import tempfile


def read_response(path):
    return shlex.split(Path(path).read_text(encoding="utf-8"))


@lru_cache(maxsize=None)
def mount_path(mount):
    return subprocess.check_output(["cygpath", "-m", mount], text=True).strip().rstrip("/")


@lru_cache(maxsize=None)
def windows_path(path):
    drive = re.fullmatch(r"/([a-zA-Z])(/.*)?", path)
    if drive:
        return f"{drive[1].upper()}:{drive[2] or '/'}"
    for mount in (os.environ.get("DEVKITPRO", "/opt/devkitpro"), "/tmp", "/usr", "/"):
        if path == mount or path.startswith(mount.rstrip("/") + "/"):
            return mount_path(mount) + "/" + path[len(mount):].lstrip("/")
    return path


def convert(argument):
    if argument.startswith("/"):
        return windows_path(argument)
    if argument.startswith("-Wl,"):
        return ",".join(convert(part) for part in argument.split(","))
    for flag in ("-I", "-L", "-F", "-isystem", "-iquote", "-idirafter", "-specs=", "--sysroot=",
                 "--version-script=", "--script=", "--dependency-file=", "-T"):
        if argument.startswith(flag + "/"):
            return flag + windows_path(argument[len(flag):])
    return argument


def response_file(path, arguments):
    with Path(path).open("w", encoding="utf-8") as output:
        for argument in arguments:
            escaped = convert(argument).replace("\\", "\\\\").replace('"', '\\"')
            output.write(f'"{escaped}"\n')
    return "@" + windows_path(str(Path(path).resolve()))


def main(arguments):
    if not any(arg.startswith("@") for arg in arguments[1:]):
        os.execv(arguments[0], arguments)
    with tempfile.TemporaryDirectory(prefix="switch2-rsp-") as temporary:
        converted = [arguments[0]]
        for index, arg in enumerate(arguments[1:]):
            if arg.startswith("@"):
                path = Path(temporary) / f"{index}.rsp"
                arg = response_file(path, read_response(arg[1:]))
            converted.append(arg)
        return subprocess.call(converted)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
