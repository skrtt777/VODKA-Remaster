param([string]$Pacote='..\Enviar\Dimas-Vodka-0.5.3.zip',[switch]$Teste)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$z=[IO.Compression.ZipFile]::OpenRead((Resolve-Path $Pacote).Path)
try{
    $r=[IO.StreamReader]::new($z.GetEntry('Arquivos/versao.txt').Open())
    try{if($r.ReadToEnd().Trim() -ne '0.5.3'){throw 'Pacote incorreto'}}finally{$r.Dispose()}
}finally{$z.Dispose()}
$options=if($Teste){'/define:TESTE','/target:exe','/out:Teste-Facil.exe'}else{'/target:winexe','/out:Dimas-Vodka-RX7600.exe'}
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /win32icon:logo.ico /platform:x64 /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll "/resource:$Pacote,pacote" /resource:Facil.ps1,facil @options Facil.cs
if($LASTEXITCODE){throw 'Erro de compilação'}
if($Teste){& .\Teste-Facil.exe;if($LASTEXITCODE){throw 'Erro no teste'}}
