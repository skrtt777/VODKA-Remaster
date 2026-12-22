"""Build 0.5.10 from the unmodified 0.5.6 release payload, preserving the engine and runtimes."""
import hashlib
import json
import sys
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parent
source = Path(sys.argv[1]).resolve()
if hashlib.sha256(source.read_bytes()).hexdigest() != "649c463eee17ee617f9d4a7d4008b90879fcc7f30304e5990236aa0c29609ebf":
    raise ValueError("Use o ZIP de --fontes do instalador oficial 0.5.6.")
version = (root / "versao.txt").read_text().strip()
if version != "0.5.10":
    raise ValueError("Esta montagem é específica para a atualização de manutenção.")
dest = root / "Enviar" / ("Dimas-Vodka-" + version + ".zip")
dest.parent.mkdir(exist_ok=True)
patch = {}
for name in ("Aviso.ps1", "Mouse.ps1", "Padrao/bindings.ini", "Atualizar.ps1", "AtualizacaoUI.ps1", "CanalBeta.ps1", "Menu.ps1", "Dimas Vodka.cmd", "Painel.exe", "versao.txt"):
    patch["Arquivos/"+name] = (root / name).read_bytes()
for name in ("Empacotar.py", "Manutencao.py", "Painel.cs", "Compilar-Painel.ps1", "Facil.cs", "Facil.ps1", "Criar-Facil.ps1", "indexar.py"):
    patch["Fontes/"+name] = (root / name).read_bytes()
patch["Fontes/tests/mouse.ps1"] = (root / "tests/mouse.ps1").read_bytes()
patch["Fontes/tests/aviso.ps1"] = (root / "tests/aviso.ps1").read_bytes()
for name in ("Instalar.ps1", "INSTRUCOES.txt"):
    patch[name] = (root / name).read_bytes()
temp = dest.with_suffix(".tmp")
manifest = {}
with zipfile.ZipFile(source) as original, zipfile.ZipFile(temp,"w",zipfile.ZIP_DEFLATED,compresslevel=5) as out:
    for name in dict.fromkeys(original.namelist()+list(patch)):
        if name=="manifesto.json":
            continue
        data=patch[name] if name in patch else original.read(name)
        if name=="Fontes/ORIGEM.txt":
            data=data.replace(b"Dimas Vodka 0.5.6",b"Dimas Vodka 0.5.10")
            data+="\nEixo vertical do mouse normal por padrão. Aviso de diagnóstico na instalação e na abertura. Manutenção do painel e do F4. Motor e dependências preservados da versão 0.5.6.\n".encode()
        if name.startswith("Arquivos/"):
            manifest[str(Path(name[9:])).replace("/","\\")]=hashlib.sha256(data).hexdigest()
        out.writestr(name,data)
    out.writestr("manifesto.json",json.dumps(manifest,indent=2))
with zipfile.ZipFile(temp) as test:
    if test.testzip() or len(test.namelist())!=len(set(n.lower() for n in test.namelist())):
        raise ValueError("Pacote inconsistente.")
temp.replace(dest)
print(dest,len(manifest),"arquivos do programa")
