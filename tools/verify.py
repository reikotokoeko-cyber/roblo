"""Offline verification of the pinned editable place. No API requests and no credentials."""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
NAME = "Geroi_Winter.rbxlx"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run(directory, *args):
    subprocess.run([str(a) for a in args], cwd=directory, check=True)


def verify_xml(path):
    root = ET.parse(path)
    expected = {}
    for f in (ROOT / "src").rglob("*.luau"):
        cl = "LocalScript" if ".client." in f.name else "Script" if ".server." in f.name else "ModuleScript"
        expected[(cl, f.name.split(".")[0])] = f.read_text(encoding="utf-8")
    actual = {}
    for i in root.iter("Item"):
        cl = i.get("class")
        if cl in {"Script", "LocalScript", "ModuleScript"}:
            p = i.find("Properties")
            key = (cl, p.find("*[@name='Name']").text)
            assert key not in actual, key
            actual[key] = p.find("*[@name='Source']").text
        assert cl not in {"EditableImage", "EditableMesh", "UnionOperation", "SurfaceAppearance",
                          "MeshPart", "WrapLayer", "WrapTarget", "NegateOperation"}, cl
    assert len(expected) == 18 and expected == actual, "Source mismatch"
    print("PASS: all 18 scripts match source. SHA256", sha(path), flush=True)


def main():
    args = argparse.ArgumentParser(description="Local checks only. No network, cloud saves or release.")
    args.add_argument("--full", action="store_true", help="Rebuild in a scratch copy and run Luau and Lune")
    args.add_argument("--sha256", help="Check exact release digest")
    options = args.parse_args()
    if not __debug__:
        raise RuntimeError("Enable Python assertions")
    path = ROOT / NAME
    if path.exists():
        verify_xml(path)
    elif not options.full:
        raise SystemExit("Run rojo build default.project.json -o " + NAME + " first, or use --full")
    if path.exists() and options.sha256 and options.sha256 != sha(path):
        raise SystemExit("The selected build has a different hash")
    if not options.full:
        return
    for command in ("rojo", "lune", "luau"):
        if not shutil.which(command):
            raise SystemExit("Missing tool: " + command)
    with tempfile.TemporaryDirectory(prefix="geroi-winter-") as folder:
        project = Path(folder)
        for name in ("generated", "src", "tools", "tests"):
            shutil.copytree(ROOT / name, project / name, ignore=shutil.ignore_patterns("__pycache__"))
        (project / "notes").mkdir()
        shutil.copy2(ROOT / "notes" / "Catalog.md", project / "notes" / "Catalog.md")
        shutil.copy2(ROOT / "default.project.json", project / "default.project.json")
        build = project / NAME
        run(project, "rojo", "build", "default.project.json", "-o", NAME)
        verify_xml(build)
        if options.sha256 and options.sha256 != sha(build):
            raise SystemExit("Rebuild does not match requested release digest")
        if path.exists():
            assert sha(path) == sha(build), "Existing map differs from the checked-in sources"
        reference = sha(build)
        run(project, "lune", "run", "tools/world")
        run(project, "rojo", "build", "default.project.json", "-o", NAME)
        assert sha(build) == reference, "Model regeneration changed the map. Check edits and pinned tool versions."
        print("PASS: clean regeneration of Camp, Tent and Buildings matches the prebuilt models byte for byte in the place.", flush=True)
        run(project, "lune", "run", "tools/inspect", NAME)
        run(project, "lune", "run", "tests/geometry", NAME)
        run(project, "lune", "run", "tests/catalog")
        run(project, "lune", "run", "tests/view", NAME)
        run(project, "luau", "tests/looks.luau", "tests/hud.luau", "tests/flow.luau", "tests/stress.luau", "tests/winter.luau", "tests/motion.luau", "tests/migration.luau", "tests/town.luau")
        for mode in ("studio", "cloud"):
            run(project, "lune", "run", "tests/engine", NAME, mode)
        run(project,"lune","run","tests/engine", NAME, "cloud","solstice")
    print("PASS: offline only. Roblox, Studio, live cloud storage and Android were not exercised.")


if __name__ == "__main__":
    main()
