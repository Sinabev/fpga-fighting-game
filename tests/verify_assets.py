"""Check every ROM initializer against its declared dimensions and every Quartus source path."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]

def parameters(text):
    env = {}
    for match in re.finditer(r'\b(?:localparam|parameter)\s+(\w+)\s*=\s*([^;,\n]+)', text):
        name, expr = match.groups()
        expr = re.sub(r"\d+'d(\d+)", r'\1', expr).replace('_','_')
        if re.fullmatch(r'[\w\d\s*+\-/()]+', expr):
            try:
                value = eval(expr, {'__builtins__': {}}, env)
                if isinstance(value, int): env[name] = value
            except (NameError, SyntaxError, TypeError): pass
    return env

def main():
    paths = set(); reads = 0; pixels=0
    for p in ROOT.glob('*.v'):
        text = re.sub(r'//[^\n]*|/\*.*?\*/', '', p.read_text(), flags=re.S)
        for start,end in [('begin','end'),('case','endcase'),('module','endmodule'),('function','endfunction')]:
            assert len(re.findall(r'\b'+start+r'\b',text))==len(re.findall(r'\b'+end+r'\b',text)),p
        env = parameters(text)
        mems = {m[1]:env[m[2]] for m in re.finditer(r'reg\s*\[2:0\]\s*(\w+)\s*\[0:(\w+)\s*-\s*1\]', text)}
        for path, mem in re.findall(r'\$readmemh\("([^\"]+)",\s*(\w+)\)', text):
            file = ROOT/path; values = file.read_text().split(); assert len(values)==mems[mem],(path,len(values),mems[mem]); assert set(values)<=set('01234567'),path
            paths.add(file.resolve()); reads+=1; pixels+=len(values)
    qsf=(ROOT/'EE314VGA.qsf').read_text()
    listed=set(re.findall(r'-name VERILOG_FILE (\S+)',qsf)); assert listed=={p.name for p in ROOT.glob('*.v')},listed
    for f in re.findall(r'-name (?:VERILOG_FILE|SDC_FILE) (\S+)',qsf):assert (ROOT/f).is_file(),f
    assert len(re.findall(r'set_location_assignment\s+PIN_\w+\s+-to\s+GPIO\[[345]\]',qsf))==3
    rom=parameters((ROOT/'image_memory.v').read_text()); engine=parameters((ROOT/'image_2player.v').read_text())
    for state in ('S0','S1','S2','S5','S6','S7','S8'):
        for key in ('IMAGE_WIDTH_','IMAGE_HEIGHT_'):assert rom[key+state]==engine[key+state],state
    print(f'PASS: {len(paths)} unique ROM files, {reads} initializers, {pixels:,} pixel entries including reused frames; {len(listed)} RTL source paths; sprite dimensions and GPIO assignments.')

if __name__=='__main__':main()
