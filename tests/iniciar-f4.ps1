# Lança processos locais sem janela. Não abre uma partida nem envia teclas.
param([ValidateRange(1,100)][int]$Repeticoes=12,[string]$Painel)
$ErrorActionPreference='Stop'
if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche a partida e o F4 para o teste isolado.'}
$project=Split-Path $PSScriptRoot -Parent
if(!$Painel){$Painel="$project\Painel.exe"}
$tmp=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$work=Join-Path $tmp ('DV-PanelBoot-'+[guid]::NewGuid().ToString('N'))
$runtime="$work\runtime"
$cfg="$runtime\data\7952987A"
function Start-LocalTest($exe,$arguments,$dir,[string]$session=''){
    $info=[Diagnostics.ProcessStartInfo]::new($exe,$arguments)
    $info.UseShellExecute=$false
    $info.WorkingDirectory=$dir
    $info.WindowStyle='Hidden'
    $info.CreateNoWindow=$true
    foreach($key in @($info.EnvironmentVariables.Keys)){
        if($key -like 'REMASTER_*'){$info.EnvironmentVariables.Remove($key)}
    }
    if($session){$info.EnvironmentVariables['REMASTER_PANEL_SESSION']=$session}
    [Diagnostics.Process]::Start($info)
}
function Read-StartupLog([string]$path,[long]$offset){
    # ReadAllText abre com FileShare.Read. Em uma consulta que coincide com
    # a abertura de AppendAllText, o próprio teste impedia o F4 de escrever.
    $file=[IO.File]::Open($path,'Open','Read',([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    try{
        [void]$file.Seek($offset,[IO.SeekOrigin]::Begin)
        $reader=[IO.StreamReader]::new($file,[Text.Encoding]::UTF8,$true)
        try{return $reader.ReadToEnd()}finally{$reader.Dispose()}
    }finally{$file.Dispose()}
}
function Check-Startup([bool]$wrong,[int]$code=0,[switch]$integrado){
    $nonce='Local\DV-F4-'+[guid]::NewGuid().ToString('N')
    $exit=[Threading.EventWaitHandle]::new($false,'ManualReset',$nonce)
    $engine=$panel=$go=$ready=$null
    $session=''
    if($integrado){
        $session=[guid]::NewGuid().ToString('N')
        $go=[Threading.EventWaitHandle]::new($false,'ManualReset',"$nonce-start")
        $ready=[Threading.EventWaitHandle]::new($false,'ManualReset',"$nonce-ready")
    }
    try{
        $origin=if($wrong){"$work\outra"}else{$runtime}
        $id=(Get-Date -Format 'yyyyMMdd-HHmmss-fff')+'-modo2'
        $target="$work\resultados\$id"
        [IO.File]::WriteAllText("$target.pending",'Aguardando')
        $engine=Start-LocalTest "$origin\vodka.exe" "$nonce $code $session" $origin
        # O Windows pode reutilizar o PID de uma rodada anterior. O teste
        # só confirma mensagens escritas desde o início DESTA tentativa.
        $log=[IO.FileInfo]::new("$work\painel.log")
        if(!$wrong -and !$log.Exists){
            [IO.File]::AppendAllText($log.FullName,"Teste de PID reutilizado • Monitorando Dimas Vodka $($engine.Id)`r`n")
            $log.Refresh()
        }
        $offset=if($log.Exists){$log.Length}else{0}
        $panel=Start-LocalTest "$work\Painel.exe" "$($engine.Id) 0 $id" $work $session
        if($wrong){
            if(!$panel.WaitForExit(4000) -or $panel.ExitCode -ne 2 -or [IO.File]::Exists("$target.exit")){throw 'Outra instalação aceita.'}
            return
        }
        $started=$false
        $clock=[Diagnostics.Stopwatch]::StartNew()
        while($clock.ElapsedMilliseconds -lt 6000){
            if($panel.WaitForExit(40)){break}
            if([IO.File]::Exists("$work\painel.log")){
                try{$started=(Read-StartupLog "$work\painel.log" $offset).Contains("Monitorando Dimas Vodka $($engine.Id)"+[Environment]::NewLine)}catch [IO.IOException]{continue}
                if($started){break}
            }
        }
        if(!$started -or $panel.HasExited -or $engine.HasExited){
            if(Test-Path "$work\painel.log"){Get-Content "$work\painel.log" -Tail 3 -Encoding UTF8}
            $status=if($panel.HasExited){"código $($panel.ExitCode)"}else{'em execução'}
            throw "O F4 não confirmou a abertura. Motor $($engine.Id), painel $status, registro encontrado $started."
        }
        if($integrado){
            # O servidor deve recusar este PID, aceitar o motor certo e
            # voltar a escutar depois da desconexão no meio de uma mensagem.
            $probe=[IO.Pipes.NamedPipeClientStream]::new('.',"DimasVodka-$session",[IO.Pipes.PipeDirection]::InOut)
            try{
                $probe.Connect(4000)
                $bad=[byte[]]::new(32)
                [BitConverter]::GetBytes([int]0x314D5644).CopyTo($bad,0)
                $accepted=$false
                try{$probe.Write($bad,0,32);$accepted=($probe.ReadByte() -ge 0)}catch [IO.IOException]{}
                if($accepted){throw 'O painel aceitou o PID incorreto.'}
            }finally{$probe.Dispose()}
            [void]$go.Set()
            if(!$ready.WaitOne(8000)){throw 'O canal integrado não voltou.'}
        }
    }finally{
        if($go){[void]$go.Set();$go.Dispose()}
        if($ready){$ready.Dispose()}
        [void]$exit.Set()
        $exit.Dispose()
        if($engine -and !$engine.WaitForExit(5000)){throw 'O processo de teste não encerrou.'}
        if($panel -and !$panel.WaitForExit(5000)){throw 'O F4 permaneceu aberto após a saída.'}
    }
    if(![IO.File]::Exists("$target.exit")){
        if(Test-Path "$work\painel.log"){Get-Content "$work\painel.log" -Tail 5 -Encoding UTF8}
        throw "Partida $id sem confirmação. Código do motor $($engine.ExitCode), F4 $($panel.ExitCode), PID $($engine.Id)."
    }
    if([IO.File]::ReadAllText("$target.exit") -cne [string]$code){throw 'Status de saída incorreto.'}
    if($engine.ExitCode -ne $code -or $panel.ExitCode -ne 0){throw 'Falha no encerramento do processo de teste.'}
    $engine.Dispose()
    $panel.Dispose()
}
try{
    foreach($path in $work,$cfg,"$work\outra","$work\Mods","$work\resultados"){[void][IO.Directory]::CreateDirectory($path)}
    Copy-Item "$project\Padrao\settings.ini" $cfg
    Copy-Item "$project\Padrao\bindings.ini" $runtime
    Copy-Item "$project\opcoes.json","$project\logo.png" $work
    Copy-Item -LiteralPath $Painel -Destination "$work\Painel.exe"
    [IO.File]::WriteAllText("$work\preferencias.json",'{"Resolution":2,"ConsoleModel":"series-s"}')
    $source=@"
using System;
using System.IO;
using System.IO.Pipes;
using System.Threading;
class LocalFixture {
    static void PollChannel(string session){
        for(int attempt=0;attempt<2;attempt++){
            using(var pipe=new NamedPipeClientStream(".", "DimasVodka-"+session,PipeDirection.InOut)){
                pipe.Connect(3600);
                var bytes=new byte[32];
                BitConverter.GetBytes(0x314D5644).CopyTo(bytes,0);
                pipe.Write(bytes,0,bytes.Length);
                var response=new BinaryReader(pipe);
                for(int i=0;i<7;i++)if(response.ReadUInt32()!=(i==0?0x314D5644:0))throw new IOException();
                if(attempt==0)pipe.Write(bytes,0,3);
            }
        }
    }
    static int Main(string[] args){
        using(var quit=EventWaitHandle.OpenExisting(args[0])){
            if(args.Length==3){
                try{
                    using(var go=EventWaitHandle.OpenExisting(args[0]+"-start"))
                    using(var ready=EventWaitHandle.OpenExisting(args[0]+"-ready")){
                        if(!go.WaitOne(11500))return 81;
                        PollChannel(args[2]);
                        ready.Set();
                    }
                }catch(Exception){return 82;}
            }
            return quit.WaitOne(9000) ? int.Parse(args[1]) : 1;
        }
    }
}
"@
    [IO.File]::WriteAllText("$work\fixture.cs",$source)
    & "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe "/out:$runtime\vodka.exe" "$work\fixture.cs"
    if($LASTEXITCODE){throw 'Compilação do processo de teste'}
    Copy-Item "$runtime\vodka.exe" "$work\outra"
    for($i=0;$i -lt $Repeticoes;$i++){Check-Startup $false}
    Check-Startup $false -integrado
    Check-Startup $false -code 17
    Check-Startup $true
    "F4 • $Repeticoes inícios e encerramentos locais, instalação incorreta recusada, PID e reconexão verificados"
}finally{
    if([IO.Directory]::Exists($work) -and [IO.Path]::GetDirectoryName($work) -eq $tmp.TrimEnd('\') -and
        [IO.Path]::GetFileName($work) -match '^DV-PanelBoot-[0-9a-f]{32}$' -and
        !([IO.File]::GetAttributes($work) -band [IO.FileAttributes]::ReparsePoint)){
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
