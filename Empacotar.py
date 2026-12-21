from pathlib import Path
import hashlib, subprocess, json, zipfile, datetime, os
os.chdir(Path(__file__).resolve().parent)
version=Path("versao.txt").read_text().strip()
engine=Path("motores/remaster.exe")
assert "f7ddeb45223fe888" in subprocess.check_output([engine,"shader-key"],text=True)
def git(*args): return subprocess.check_output(["git",*args],cwd="upstream")
git("diff","--check")
changes=git("diff","--binary")
newpaths=['crates/larp-hle/src/settings/menu/remaster.rs','crates/larp-hle/src/vehicle_meter.rs','crates/larp-overlay/src/dial.rs']
extra=b''
for newpath in newpaths:
    new=subprocess.run(["git","diff","--no-index","--","/dev/null",newpath],cwd="upstream",capture_output=True)
    assert new.returncode==1 and b"new file mode" in new.stdout
    extra+=new.stdout
Path("remaster.patch").write_bytes(changes+extra)
git("apply","--reverse","--check","../remaster.patch")
out=Path("Enviar")
out.mkdir(exist_ok=True)
dest=out/("Remaster-"+version+".zip")
temp=dest.with_suffix(".tmp")
with zipfile.ZipFile(temp,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=5) as z:
    manifest={}
    for name in ["Campanha.ps1","Menu.ps1","Painel.exe","VODKA Remaster.cmd","motores/remaster.exe","versao.txt","LICENSE",'RX 7600 - AMD FG 2x.cmd','RX 7600 - Sem FG.cmd','Teste de estabilidade.cmd','Resumo RX.cmd','Resumo.ps1','AMD/amd_fidelityfx_framegeneration_dx12.dll','AMD/amd_fidelityfx_loader_dx12.dll','AMD/amd_fidelityfx_upscaler_dx12.dll','AMD/LICENSE.md']:
        src=Path(name) if name!="LICENSE" else Path("upstream/LICENSE")
        if name.startswith("AMD/"):src=Path("runtime/fsr")/src.name
        data=src.read_bytes()
        if name=="Campanha.ps1":assert b"G:\\" not in data
        if name=="motores/remaster.exe":
            # Normalize Cargo's absolute source directory in the unsigned distribution copy.
            local=str(Path("upstream/crates/larp-core").resolve()).encode()
            if local in data:
                base=b"C:\\Build\\"
                tail=b"\\upstream\\crates\\larp-core"
                assert len(local)>len(base)+len(tail)
                data=data.replace(local,base+b"_"*(len(local)-len(base)-len(tail))+tail)
            assert str(Path.home()).lower().encode() not in data.lower()
        z.writestr("Arquivos/"+name,data)
        manifest[str(Path(name))]=hashlib.sha256(data).hexdigest()
    z.writestr("manifesto.json",json.dumps(manifest,indent=2))
    for name in ["Instalar.ps1","Instalar ou atualizar.cmd","INSTRUCOES.txt"]:
        z.write(name)
    for name in ["Recompilar.ps1","Painel.cs","remaster.patch","Empacotar.py"]:
        z.write(name,"Fontes/"+name)
    z.writestr("Fontes/ORIGEM.txt","VODKA 0.8.1 + Remaster "+version+" / "+datetime.date.today().isoformat()+"\n"+git("rev-parse","HEAD").decode()+"\nGPL-3.0-or-later. Alterações incluídas em remaster.patch e já aplicadas na pasta upstream.\nCrie motores e rode Recompilar.ps1 com Rust MSVC. Painel com csc /target:winexe Painel.cs.\n")
    names=git("ls-files","-z").decode().strip("\0").split("\0")+newpaths
    for name in names:
        src=Path("upstream")/name
        assert src.is_file() and not src.is_symlink(),name
        z.write(src,"Fontes/upstream/"+name)
with zipfile.ZipFile(temp) as ziptest: assert ziptest.testzip() is None
os.replace(temp,dest)
print(dest,dest.stat().st_size,hashlib.sha256(dest.read_bytes()).hexdigest())
