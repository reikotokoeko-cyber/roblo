"""Install the verified Linux CLI tools into a private, per-run directory."""
import hashlib
import io
import os
import platform
import sys
import urllib.parse
import urllib.request
import zipfile
from pathlib import Path

# Project, release tag, ZIP, ZIP bytes, ZIP SHA-256, extracted CLI SHA-256.
TOOLS = {
    "rojo": ("rojo-rbx/rojo", "v7.8.1", "rojo-7.8.1-linux-x86_64.zip", 6360706,
             "4d451aa970f3c5f2bd28382fab7998c4e4e15c2090ba5dbd59b807d6eeacd863",
             "a8b7d86abd6d4fded83975acb6849562f693f875eb0c37c14e728ef25cbb79f7"),
    "lune": ("lune-org/lune", "v0.11.2", "lune-0.11.2-linux-x86_64.zip", 5642405,
             "319d7ffaca3a0c18ce3bea918f05a9c4d92baec66b9dde4b497d528bdead6b7e",
             "98751224493bd3ada0fe1d7ca621fab1a88e7f50cdb698ab13f19ad0e79e1840"),
    "luau": ("luau-lang/luau", "0.751", "luau-ubuntu.zip", 7995275,
             "5078ded062b0fbc9a9250974b4bcaa6cd10886c24ca4cefa75ef6ab6bd4af1e9",
             "2df43919213daf7cd84b822f96793c8382da5c8c6ae17d41d99ba1d6f48c6f58"),
}


def check_url(url):
    u = urllib.parse.urlsplit(url)
    if u.scheme != "https" or u.netloc not in {
        "github.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com"
    }:
        raise ValueError("Unexpected download host")


class Releases(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        check_url(newurl)
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def install(folder):
    if not sys.platform.startswith("linux") or platform.machine() != "x86_64":
        raise SystemExit("The pinned tools require Linux x86_64.")
    folder.mkdir(mode=0o700, parents=False, exist_ok=False)
    client = urllib.request.build_opener(Releases())
    for name, (repo, tag, archive, size, zip_hash, exe_hash) in TOOLS.items():
        url = f"https://github.com/{repo}/releases/download/{tag}/{archive}"
        check_url(url)
        with client.open(url, timeout=75) as response:
            check_url(response.geturl())
            data = response.read(size + 1)
        if len(data) != size or hashlib.sha256(data).hexdigest() != zip_hash:
            raise SystemExit(f"Unexpected {name} archive. Nothing executed.")
        with zipfile.ZipFile(io.BytesIO(data)) as z:
            binary = z.read(name)
        if hashlib.sha256(binary).hexdigest() != exe_hash:
            raise SystemExit(f"Unexpected {name} executable. Nothing executed.")
        dest = folder / name
        with dest.open("xb") as f:
            f.write(binary)
        dest.chmod(0o700)
        print(f"{name} {tag} checked at both levels")


if __name__ == "__main__":
    install(Path(os.environ["RUNNER_TEMP"]).resolve() / "winter-tools")
