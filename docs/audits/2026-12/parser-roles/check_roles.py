from pathlib import Path
import subprocess,sys,os,tempfile
root=Path(sys.argv[1]).resolve(strict=True)
runner=Path(sys.argv[2]).absolute()
assert (root/'provenance/icky-source.txt').read_text().strip()=='4165c6af32cd6f0e220eb59434129ab7cf790508'
cases={'x ∈ A':['name','glyph','name'],'A ∋ x':['name','glyph','name'],'ε':['constant'],'∞':['constant'],'−∞':['glyph','constant'],'√−1':['glyph','glyph','natural'],'ε ∈':None,'x ∋':None,'ε ∈ (−∞)':['constant','glyph','group','glyph','constant'],'ε ∈ (−∞':None}
print('version\tinput\texit\tobserved_roles')
with tempfile.TemporaryDirectory() as tmp:
 source=Path(tmp)/'expression'
 for version,flag in enumerate(['--parse','--parse-v2','--parse-v3'],1):
  for example,expected in cases.items():
   source.write_bytes(example.encode())
   r=subprocess.run([runner,root/'launch.grease',root,'parser',flag,source],capture_output=True,timeout=8,env=dict(os.environ,ASAN_OPTIONS='detect_leaks=0'))
   rows=[s.split('\t') for s in r.stdout.decode().splitlines()]
   assert rows and rows[0][0:2]==['ICKY-LOCATED',str(version)],(r.stderr,r.stdout)
   if version==3:assert rows[1]==['source',str(len(example)),str(len(example.encode())),example.encode().hex()]
   tokens=[t for t in rows if t[0] in ['name','glyph','natural','constant','group']]
   observed=[t[0] for t in tokens]
   print(version,example,r.returncode,','.join(observed),sep='\t')
   if expected is None:
    assert r.returncode==1 and not observed and not any(t[0]=='ok' for t in rows),r.stdout
   else:
    assert r.returncode==0 and observed==expected,r.stdout
    if version==3:
     for t in tokens:
      if t[0]!='group':
       assert bytes.fromhex(t[-1])==example.encode()[int(t[8]):int(t[9])],t
