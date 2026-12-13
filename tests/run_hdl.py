"""Compile and run the actual HDL tests from the project root (ROM paths are relative)."""
from pathlib import Path
import shutil, subprocess, tempfile

ROOT = Path(__file__).resolve().parents[1]

def main():
    if not shutil.which('iverilog') or not shutil.which('vvp'):
        raise SystemExit('Install Icarus Verilog (iverilog and vvp) before running RTL tests.')
    sources = sorted(str(p) for p in ROOT.glob('*.v'))
    with tempfile.TemporaryDirectory() as tmp:
        for test in sorted((ROOT/'tests').glob('tb_*.sv')):
            out = str(Path(tmp)/test.stem)
            subprocess.run(['iverilog','-g2012','-Wall','-s',test.stem,'-o',out,*sources,str(test)],cwd=ROOT,check=True,timeout=120)
            subprocess.run(['vvp',out],cwd=ROOT,check=True,timeout=600)
    print('All RTL simulations completed.')

if __name__ == '__main__':
    main()
