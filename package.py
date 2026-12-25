"""Build only module files and verify the unmodified ARM64 binaries."""
import hashlib
from pathlib import Path
import subprocess
import zipfile

root = Path(__file__).resolve().parent
out = root / "build"
out.mkdir(exist_ok=True)
version = next(line.split("=",1)[1] for line in (root/"module.prop").read_text().splitlines() if line.startswith("version="))
name = f"ZFlip5-EasyTier-Archive-{version}-arm64"
base = subprocess.check_output(["git","rev-list","--max-parents=0","HEAD"],cwd=root,text=True).strip()
subprocess.run(["git", "diff", "--quiet", "HEAD", "--"], cwd=root, check=True)
files = subprocess.check_output(["git","ls-files"],cwd=root,text=True).splitlines()
if not base.startswith("054d54f8ce04"):
    raise SystemExit("需要完整 Git 历史，请使用 git fetch --unshallow")
dest = out / (name + ".zip")
with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for item in files:
        if item.startswith(("tests/", "system/", "docs/", ".github/")) or item in ("package.py", "README.md", ".gitignore"):
            continue
        z.write(root / item, item)
with zipfile.ZipFile(dest) as z:
    assert z.testzip() is None
    for item in ["module.prop","webroot/index.html","service.sh","action.sh","config/config.toml"]:
        assert item in z.namelist()
    for item in z.namelist():
        if item.startswith(("easytier-", "webroot/assets/")):
            assert z.read(item) == subprocess.check_output(["git","show",base+":"+item],cwd=root)
        if item.endswith(".sh"):
            subprocess.run(["sh","-n",item],cwd=root,check=True)
            assert z.getinfo(item).external_attr >> 16 & 0o100
digest = hashlib.sha256(dest.read_bytes()).hexdigest()
(out / (dest.name + ".sha256")).write_text(digest+"  "+dest.name+"\n")
(out / (name+".patch")).write_bytes(subprocess.check_output(["git","diff","--binary",base,"HEAD"],cwd=root))
subprocess.run(["git","archive","--format=zip","-o",str(out/(name+"-source.zip")),"HEAD"],cwd=root,check=True)
print(dest,digest)
