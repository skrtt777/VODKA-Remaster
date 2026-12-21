# Generates an index of compressed file ranges in the one public installer.
import hashlib,json,mmap,struct,sys,zipfile
from pathlib import Path
v=Path('versao.txt').read_text().strip()
exe=Path('Dimas-Vodka.exe')
with open(sys.argv[1],'rb') as src,zipfile.ZipFile(src) as z,exe.open('rb') as f,mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ) as m:
    src.seek(0)
    base=m.find(src.read(256))
    if base<0 or hashlib.sha256(m[base:base+Path(sys.argv[1]).stat().st_size]).digest()!=hashlib.sha256(Path(sys.argv[1]).read_bytes()).digest():
        raise ValueError('O executável não contém este pacote')
    if z.read('Arquivos/versao.txt').decode().strip()!=v:raise ValueError('Versão divergente')
    files=[]
    installer=None
    for e in z.infolist():
        bootstrap=e.filename=='Instalar.ps1'
        if not bootstrap and not e.filename.startswith('Arquivos/'):continue
        if e.compress_type!=zipfile.ZIP_DEFLATED or e.flag_bits&1:raise ValueError(e.filename)
        k=base+e.header_offset
        a,b=struct.unpack_from('<HH',m,k+26)
        entry=dict(path=e.filename if bootstrap else e.filename[9:],offset=k+30+a+b,length=e.compress_size,size=e.file_size,sha=hashlib.sha256(z.read(e)).hexdigest())
        if bootstrap:
            if installer:raise ValueError('Instalador repetido')
            installer=entry
        else:files.append(entry)
    if not installer:raise ValueError('Instalador da beta ausente')
    print(json.dumps(dict(app='DimasVodka',channel='beta',schema=1,version=v,bytes=len(m),installer=installer,files=files),separators=(',',':')))
