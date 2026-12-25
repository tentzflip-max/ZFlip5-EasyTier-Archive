"""Build only module files and verify the unmodified ARM64 binaries."""
import hashlib
from pathlib import Path
import subprocess
import zipfile

root = Path(__file__).resolve().parent
out = root.parents[1] / "build"
out.mkdir(exist_ok=True)
name = "EasyTier-Module-v1.0.1-arm64"
base = subprocess.check_output(["git","rev-list","--max-parents=0","HEAD"],cwd=root,text=True).strip()
files = subprocess.check_output(["git","ls-files"],cwd=root,text=True).splitlines()
dest = out / (name + ".zip")
with zipfile.ZipFile(dest, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for item in files:
        if item.startswith(("tests/", "system/")) or item in ("package.py", "README.md", "LICENSE", ".gitignore"):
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
