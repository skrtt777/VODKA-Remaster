param([string]$Pacote='..\Enviar\Remaster-0.4.1.zip',[switch]$Teste)
$ErrorActionPreference='Stop'
if((Get-FileHash -LiteralPath $Pacote).Hash -ne '1F2526774AEBBA8F08D2E334E71C32C2690D1DBA04DF4249F677B40257A293CC'){throw 'Use o ZIP original 0.4.1'}
$options=if($Teste){'/define:TESTE','/target:exe','/out:Teste-Facil.exe'}else{'/target:winexe','/out:Instalar-RX7600.exe'}
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /platform:x64 /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll "/resource:$Pacote,pacote" /resource:Facil.ps1,facil @options Facil.cs
if($LASTEXITCODE){throw 'Erro de compilação'}
if($Teste){& .\Teste-Facil.exe;if($LASTEXITCODE){throw 'Erro no teste'}}
