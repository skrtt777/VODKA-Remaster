from pathlib import Path
import hashlib, subprocess, json, zipfile, datetime, os
os.chdir(Path(__file__).resolve().parent)
srcroot=Path(os.environ.get("REMASTER_BUILD",".")).resolve()
version=Path("versao.txt").read_text().strip()
engine=Path(os.environ.get("REMASTER_ENGINE",srcroot/"motores/remaster.exe")).resolve()
assert "Dimas Vodka 1.0.1" in subprocess.check_output([engine,"--version"],text=True)
assert "f7ddeb45223fe888" in subprocess.check_output([engine,"shader-key"],text=True)
novo=Path(os.environ.get("REMASTER_NOVO",srcroot/"motores/novo.exe")).resolve()
novosrc=Path(os.environ.get("REMASTER_NOVO_ROOT",srcroot/"upstream-novo")).resolve(strict=True)
novopaths=["crates/larp-gpu/src/heapfeed.rs","crates/larp-gpu/src/heapfeed/direct.rs","crates/larp-gpu/src/host.rs","crates/larp-gpu/src/heapfeed/free.rs","crates/larp-gpu/src/host/copysettle.rs"]
assert "f7ddeb45223fe888" in subprocess.check_output([novo,"shader-key"],text=True)
def git(*args): return subprocess.check_output(["git",*args],cwd=srcroot/"upstream")
git("diff","--check")
changes=git("diff","--binary")
newpaths=['crates/larp-hle/src/settings/menu/remaster.rs','crates/larp-hle/src/vehicle_meter.rs','crates/larp-overlay/src/dial.rs']
newpaths+=['crates/larp-gpu/src/antilag2.rs','crates/larp-gpu/antilag2/ffx_antilag2_dx12.h','crates/larp-gpu/antilag2/LICENSE.txt','crates/larp-gpu/antilag2/shim.cpp']
extra=b''
newpaths+=['apps/larp/src/translate/prepare/empty_index.rs','crates/larp-hle/src/settings/menu/dimas.rs']
for newpath in newpaths:
    new=subprocess.run(["git","diff","--no-index","--","/dev/null",newpath],cwd=srcroot/"upstream",capture_output=True)
    assert new.returncode==1 and b"new file mode" in new.stdout
    extra+=new.stdout
Path("remaster.patch").write_bytes(changes+extra)
git("apply","--reverse","--check",str(Path("remaster.patch").resolve()))
out=srcroot/"Enviar"
out.mkdir(exist_ok=True)
dest=out/("Dimas-Vodka-"+version+".zip")
temp=dest.with_suffix(".tmp")
with zipfile.ZipFile(temp,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=5) as z:
    manifest={}
    payload={name:Path(name) for name in ['Aviso.ps1','Mouse.ps1','RP.ps1','RPFim.ps1','RPUI.ps1','Ponte.ps1','CompatRTX.ps1','CompatMFG.ps1','CompatNR.ps1','Estabilidade.ps1','Progresso.ps1','Shaders.ps1','Pacotes.ps1','Catalogo.ps1','ModsUI.ps1','Controles.ps1','Perfis.ps1','Transacao.ps1','Recuperacao.ps1','Graficos.ps1','Diagnostico.ps1','Teste de estabilidade.cmd','NightDrive.mp4','Atualizar.ps1','AtualizacaoUI.ps1','Conta.ps1','ContaUI.ps1','assinatura.pub','Hardware.ps1','Personalizar.ps1','Previsao.ps1','opcoes.json','logo.png','logo.ico','tema.png','Campanha.ps1','Menu.ps1','Dimas Vodka.cmd','versao.txt','Resumo.cmd','Resumo.ps1','Ler-resumos.html','Padrao/settings.ini','Padrao/bindings.ini']}
    payload['LICENSE']=srcroot/'upstream/LICENSE'
    payload['runtime/licenses/AMD-AntiLag2-LICENSE.txt']=srcroot/'upstream/crates/larp-gpu/antilag2/LICENSE.txt'
    for mod in ('dimas-ciano','dimas-telemetria'):
        for file in ('mod.json','dados.json'):
            path=Path('Pacotes')/mod/'1.0.0'/file
            payload[path.as_posix()]=path
    for path in sorted(Path('Pacotes/rp').rglob('*')):
        if path.is_file():payload[path.as_posix()]=path
    payload['Painel.exe']=Path('Painel.exe')
    payload['dimas-online.exe']=Path('dimas-online.exe')
    payload['motores/remaster.exe']=engine
    payload['motores/novo.exe']=novo
    runtime=srcroot/'runtime'
    for n in ('amd_fidelityfx_framegeneration_dx12.dll','amd_fidelityfx_loader_dx12.dll','amd_fidelityfx_upscaler_dx12.dll','LICENSE.md'):
        payload['AMD/'+n]=runtime/'fsr'/n
    for folder,files in {
        'sdl3':['SDL3.dll','sdl3-license.txt'],
        'dlss':['nvngx_dlss.dll','LICENSE.txt'],
        'streamline':['nvngx_dlssg.dll','sl.common.dll','sl.dlss_g.dll','sl.interposer.dll','sl.pcl.dll','sl.reflex.dll','license.txt','nvngx_dlss.license.txt','reflex.license.txt','3rd-party-licenses.md']
    }.items():
        for n in files:
            payload['runtime/'+folder+'/'+n]=runtime/folder/n
    pins=(srcroot/'upstream/launcher/src-tauri/src/runtimes.rs').read_text(encoding='utf8').lower()
    assert hashlib.sha256((runtime/'sdl3/sdl3-license.txt').read_bytes()).hexdigest() in pins
    for name,path in payload.items():
        if name.endswith('.dll') and hashlib.sha256(path.read_bytes()).hexdigest() not in pins:
            raise ValueError('Componente gráfico não reconhecido: '+name)
    for n in ('Archivo-OFL.txt' ,'D3D12MA-LICENSE.txt','D3D12MA-NOTICES.txt','NIS-LICENSE.txt','VI-Ultrawide-CREDITS.txt'):
        payload['runtime/licenses/'+n]=runtime/'licenses'/n
    for n,expected in [('D3D12Core.dll','70a6d47d335b4a15180544c01a35b84474522a369dc582d85fe057313a3aeaa0'),('LICENSE.txt','c30b054818f141f016901bbb6260069bed3bdb0ee30bbad52f389258ec1a50af')]:
        f=runtime/'D3D12'/n
        assert hashlib.sha256(f.read_bytes()).hexdigest()==expected
        payload['runtime/D3D12/'+n]=f
    shaders=runtime/'shader-replace'
    h=hashlib.sha256()
    for n in sorted(f.relative_to(shaders).as_posix() for f in shaders.rglob('*') if f.is_file()):
        h.update(n.encode()+bytes(1)+hashlib.sha256((shaders/n).read_bytes()).digest())
        payload['runtime/shader-replace/'+n]=shaders/n
    assert h.hexdigest()=='07c01fdb1554eda6d3cd1116d094bc9f6fa619722bcd6c1bfff40d2850d57ebf'
    for name,src in payload.items():
        data=src.read_bytes()
        if name=="Campanha.ps1":assert b"G:\\" not in data
        if name.startswith("motores/"):
            # Normalize Cargo's absolute source directory in the unsigned distribution copy.
            # A release can be compiled from an independently verified clean checkout.
            checkout=novosrc if name.endswith("novo.exe") else Path(os.environ.get("REMASTER_COMPILATION_ROOT",srcroot/"upstream")).resolve(strict=True)
            assert (checkout/".larp-root").is_file()
            local=str((checkout/"crates/larp-core").resolve(strict=True)).encode()
            if local in data:
                base=b"C:\\Build\\"
                tail=b"\\upstream\\crates\\larp-core"
                assert len(local)>len(base)+len(tail)
                data=data.replace(local,base+b"_"*(len(local)-len(base)-len(tail))+tail)
            for encoding in ("utf-8","utf-16-le"):
                assert str(Path.home()).lower().encode(encoding) not in data.lower()
                assert str(checkout).lower().encode(encoding) not in data.lower()
            assert b"VODKA-BUILD-ID:" in data and b"DIMAS_GPU_V1 " in data
            assert b"VODKA-BUILD-ID:dev;" not in data
        z.writestr("Arquivos/"+name,data)
        manifest[str(Path(name))]=hashlib.sha256(data).hexdigest()
    z.writestr("manifesto.json",json.dumps(manifest,indent=2))
    for name in ["Instalar.ps1","Instalar ou atualizar.cmd","INSTRUCOES.txt"]:
        z.write(name)
    for name in ["Recompilar.ps1","Painel.cs","remaster.patch","motor-novo.patch","Empacotar.py","Facil.cs","Facil.ps1","Criar-Facil.ps1","indexar.py","Assinar-Versao.ps1","Compilar-Painel.ps1","Criar-Catalogo.ps1","auditar_opcoes.py","relatorio.py","teste_metricas.py","comparar_resumos.py","tests/teste_comparacao.py"]:
        z.write(name,"Fontes/"+name)
    for src in sorted(Path('tests').glob('*.ps1')):
        z.write(src,'Fontes/'+src.as_posix())
    z.writestr("Fontes/ORIGEM.txt","VODKA 0.8.1 + Dimas Vodka "+version+" / "+datetime.date.today().isoformat()+"\n"+git("rev-parse","HEAD").decode()+"\nGPL-3.0-or-later. Alterações incluídas em remaster.patch e motor-novo.patch e já aplicadas na pasta upstream.\nCrie motores e rode Recompilar.ps1 com Rust MSVC. Painel com .\\Compilar-Painel.ps1.\n")
    names=git("ls-files","-z").decode().strip("\0").split("\0")+newpaths+novopaths[-2:]
    for name in names:
        src=(novosrc if name in novopaths else srcroot/"upstream")/name
        assert src.is_file() and not src.is_symlink(),name
        z.write(src,"Fontes/upstream/"+name)
with zipfile.ZipFile(temp) as ziptest: assert ziptest.testzip() is None
os.replace(temp,dest)
print(dest,dest.stat().st_size,hashlib.sha256(dest.read_bytes()).hexdigest())
