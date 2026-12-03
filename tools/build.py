r"""Builds the playable game folder straight from the full-version archive (BattlePets.zip), without installing it.

    python tools/build.py [--zip source\BattlePets.zip] [--out game] [--force]

BattlePets.zip is "BattlePets FULL VERSION v1.0" from the Internet Archive (item battle-pets): BattlePets.exe,
help.dat, readme.txt and dat\. The folder gets those files, our ddraw.dll (build it first with build.bat) and
battlepets.ini.
"""
import argparse
import hashlib
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXE_MD5 = 'afaa6aae8be924a5c6c14c44bf783f76'   # BattlePets.exe 1.0 full version, PE time stamp 0x379899f1 (28 Jul 1999)
DLL = ROOT / 'wrapper' / 'build' / 'ddraw' / 'Release' / 'ddraw.dll'
INI = 'battlepets.ini'


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--zip', type=Path, default=ROOT / 'source' / 'BattlePets.zip')
    ap.add_argument('--out', type=Path, default=ROOT / 'game')
    ap.add_argument('--force', action='store_true', help='replace an existing output folder (settings and *.gam saves are kept)')
    a = ap.parse_args()

    if not a.zip.exists():
        sys.exit(f'archive not found: {a.zip} (give --zip)')
    if not DLL.exists():
        sys.exit(f'{DLL} is missing: run build.bat first')
    with zipfile.ZipFile(a.zip) as z:
        names = z.namelist()
        if 'BattlePets.exe' not in names:
            sys.exit(f'{a.zip} has no BattlePets.exe at its top level')
        if hashlib.md5(z.read('BattlePets.exe')).hexdigest() != EXE_MD5:
            sys.exit('BattlePets.exe is not the 1.0 full version this port supports')

        keep = ROOT / 'scratch' / 'build' / 'keep'
        shutil.rmtree(keep, ignore_errors=True)
        if a.out.exists():
            if not a.force:
                sys.exit(f'{a.out} exists: give --force to rebuild it (settings and saves are kept)')
            for f in [a.out / INI, *a.out.glob('*.gam')]:
                if f.exists():
                    keep.mkdir(parents=True, exist_ok=True)
                    shutil.move(f, keep / f.name)
            shutil.rmtree(a.out)

        print(f'building {a.out}...')
        z.extractall(a.out)
    shutil.copyfile(DLL, a.out / 'ddraw.dll')
    shutil.copyfile(ROOT / 'wrapper' / INI, a.out / INI)
    if keep.exists():
        for f in keep.iterdir():
            shutil.move(f, a.out / f.name)
    print('done: run BattlePets.exe in', a.out)


if __name__ == '__main__':
    main()
