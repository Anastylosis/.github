"""Collects the licences a program has to come with.

Writes LICENSE, the project's own, and THIRD_PARTY_LICENSES.txt, those of all
the code and embedded files its binaries contain, to the folder given as the
only argument. Runs in the module's folder. Environment:

MAIN_PACKAGE  package or pattern that is built
PLATFORMS     space-separated GOOS/GOARCH pairs
OWN_LICENSE   the project's licence; default LICENSE
EXTRA_DIRS    space-separated folders of other bundled code, such as npm packages
"""
import json, os, pathlib, re, shutil, subprocess, sys

NAMES = re.compile(r"(licen[cs]e|copying|notice|unlicense|ofl)", re.I)

def go(*args, **env):
    return subprocess.run(["go", *args], env={**os.environ, **env}, check=True,
                          stdout=subprocess.PIPE, text=True).stdout

def licences(directory):
    return {f for f in directory.iterdir()
            if f.is_file() and f.suffix != ".go" and NAMES.match(f.name)}

modules = {}  # (path, version) -> (root, licence files)
for platform in os.environ["PLATFORMS"].split():
    goos, goarch = platform.split("/")
    out = go("list", "-deps", "-json=Dir,Module,EmbedFiles",
             os.environ["MAIN_PACKAGE"], GOOS=goos, GOARCH=goarch).strip()
    at = 0
    while at < len(out):
        package, at = json.JSONDecoder().raw_decode(out, at)
        while out[at:at + 1].isspace():
            at += 1
        module = package.get("Module")
        if not module:
            continue
        root, where = pathlib.Path(module["Dir"]), pathlib.Path(package["Dir"])
        files = modules.setdefault((module["Path"], module.get("Version", "")), (root, set()))[1]
        # Embedded fonts and scripts have theirs beside them.
        for directory in {where, *((where / f).parent for f in package.get("EmbedFiles", []))}:
            while directory != root.parent:
                files |= licences(directory)
                directory = directory.parent

own = pathlib.Path(os.environ.get("OWN_LICENSE") or "LICENSE")
if not own.is_file():
    sys.exit(f"::error::there is no {own}")
goroot = pathlib.Path(go("env", "GOROOT").strip())
text = ["Software by others in this program, and its licences.\n"]
def add(title, root, files):
    text.append(f"\n==== {title}\n")
    for f in sorted(files):
        text.append(f"\n---- {f.relative_to(root).as_posix()}\n\n{f.read_text('utf-8', 'replace').strip()}\n")
add(f"Go {go('env', 'GOVERSION').strip().removeprefix('go')}", goroot, [goroot / "LICENSE"])
missing = []
for (path, version), (root, files) in sorted(modules.items()):
    if not version:  # the project itself
        files.discard(root / "LICENSE")
        if not files:
            continue
    elif not files:
        missing.append(path)
    add(f"{path} {version}".strip(), root, files)
for extra in map(pathlib.Path, os.environ.get("EXTRA_DIRS", "").split()):
    files = licences(extra)
    if not files:
        missing.append(str(extra))
    about = json.loads((extra / "package.json").read_text("utf-8")) if (extra / "package.json").is_file() else {}
    add(f"{about.get('name', extra.name)} {about.get('version', '')}".strip(), extra, files)
if missing:
    sys.exit(f"::error::no licence file in {', '.join(missing)}")

out_dir = pathlib.Path(sys.argv[1])
out_dir.mkdir(parents=True, exist_ok=True)
if own.resolve() != (out_dir / "LICENSE").resolve():
    shutil.copy(own, out_dir / "LICENSE")
(out_dir / "THIRD_PARTY_LICENSES.txt").write_text("".join(text), "utf-8")
print(f"{len(modules)} modules")
