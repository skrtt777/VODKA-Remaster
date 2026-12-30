# Ponte do Dimas Vodka Online. O app conversa só com este arquivo: um pedido JSON por linha, uma resposta JSON por linha.
# Aqui há uma lista fechada de pedidos. Nada que venha da internet vira comando, caminho ou programa.
param([string]$Base=$PSScriptRoot)
$ErrorActionPreference='Stop'
$utf8=[Text.UTF8Encoding]::new($false)
[Console]::InputEncoding=$utf8;[Console]::OutputEncoding=$utf8
. "$PSScriptRoot\Transacao.ps1"
. "$PSScriptRoot\RP.ps1"
$b=[IO.Path]::GetFullPath($Base).TrimEnd('\')
# Só nos testes: dois clientes no mesmo PC precisam de portas diferentes, e o jogo não abre.
if($env:DIMAS_ONLINE_TESTE -match '^\d{4,5}$'){$mpNet+='--jogo',$env:DIMAS_ONLINE_TESTE}
$me=@{ready=$false;go=0;since=[datetime]::MinValue;job=$null;found=[pscustomobject]@{online=$false;rows=@()};done=$false;playing=$false;opened=[datetime]::MinValue}
function Get-Saved([string]$name){try{return [IO.File]::ReadAllText("$b\RP\$name").Trim()}catch{return ''}}
function Test-Game {return [bool](Get-Process vodka -ErrorAction SilentlyContinue)}
function Find-City([string]$folder){
    $c=@(Get-MpCities $b|Where-Object{$_.folder -eq $folder})
    if(!$c.Count){throw 'Este servidor não está mais na sua lista.'}
    return $c[0]
}
function Read-Form($q){
    $set=[ordered]@{}
    if($null -ne $q.name){$set.nome=[string]$q.name}
    foreach($r in @(,@('seats','vagas','^([1-9]|1[0-2])$'))+@(,@('look','publica','^(convite|nao|sim)$'))+@(,@('pvp','pvp','^(sim|nao)$'))){
        $v=$q.($r[0]);if($null -eq $v){continue}
        if([string]$v -cnotmatch $r[2]){throw 'Confira as opções do servidor.'}
        $set[$r[1]]=[string]$v
    }
    if($q.street){
        if($q.street -notin 'vazia','viva'){throw 'Confira as opções do servidor.'}
        $n=if($q.street -eq 'viva'){28,14,26,240}else{0,0,0,0}
        $i=0;foreach($k in 'carros_andando','carros_parados','pedestres','populacao_total'){$set[$k]=$n[$i++]}
    }
    return $set
}
function Start-Look {
    if($me.job -and !$me.job.HasExited){return}
    $me.job=Start-MpSearch $b;$me.since=[datetime]::UtcNow
}
function Get-State {
    if($me.job -and $me.job.HasExited){
        $me.job=$null
        try{$me.found=Read-MpSearch ([IO.File]::ReadAllText("$b\RP\servidores.txt"))}catch{$me.found=[pscustomobject]@{online=$false;rows=@()}}
        $me.done=$true
    }
    $s=Get-MpStatus $b;$game=Test-Game
    if(!$s.on){
        $me.ready=$false;$me.go=0;$me.playing=$false
        if(!$me.job -and ([datetime]::UtcNow-$me.since).TotalSeconds -ge 20){Start-Look}
    }else{
        # A largada vale uma vez, e só para quem pediu para entrar.
        if($me.ready -and $s.go -gt $me.go){Start-City}
        $me.go=$s.go
        if($me.playing -and !$game -and ([datetime]::UtcNow-$me.opened).TotalSeconds -gt 90){$me.playing=$false;Set-MpReady $b 0}
        # Sem sinal do app por 10 minutos, a ligação se fecha sozinha.
        elseif(([datetime]::UtcNow-$me.opened).TotalSeconds -gt 60 -and !$me.playing){Set-MpReady $b ([int]$me.ready);$me.opened=[datetime]::UtcNow}
        if(!$s.own -and $s.city){$r=Get-MpRoom $b;if($r){try{Save-MpVisit $b $r.code $s.city}catch{}}}
    }
    return @{room=$s;ready=$me.ready;playing=$me.playing;game=$game;searching=[bool]$me.job;searched=$me.done;online=$me.found.online;hosting=[bool](Get-MpHost $b);servers=@(Get-MpList $b $me.found|ForEach-Object{$_})}
}
function Start-City {
    Set-MpReady $b 2
    $me.ready=$false;$me.playing=$true;$me.opened=[datetime]::UtcNow
    if($env:DIMAS_ONLINE_TESTE){return}
    Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -WindowStyle Hidden -WorkingDirectory $b -ArgumentList "-NoProfile -STA -ExecutionPolicy RemoteSigned -File `"$b\Menu.ps1`" -Cidade"
}
function Invoke-Ask($q){
    switch -CaseSensitive ([string]$q.do){
        'hello'{
            $name=Get-Saved 'nome-online.txt'
            if(!$name){$name=(Get-RpStatus $b).name}
            return @{version=(Get-MpVersion $b);name=$(if($name -and (ConvertTo-MpName $name) -ne 'Jogador'){ConvertTo-MpName $name}else{''});looks=$mpLooks;look=(Get-MpLook $b);base=$b}
        }
        'state'{return Get-State}
        'search'{Start-Look;return @{}}
        'name'{
            $n=ConvertTo-MpName ([string]$q.name);if($n -eq 'Jogador'){throw 'Escreva o seu nome.'}
            [void][IO.Directory]::CreateDirectory("$b\RP");Write-LocalText (Get-LocalPath $b 'RP/nome-online.txt') $n
            return @{name=$n}
        }
        'look'{$n=[int]$q.look;if($n -lt 0 -or $n -ge $mpLooks.Count){throw 'Escolha um personagem da lista.'};Set-MpLook $b $n;return @{look=$n}}
        'join'{
            if(Test-Game){throw 'Feche o jogo antes de entrar em outro servidor.'}
            $n=ConvertTo-MpName ([string]$q.name);if($n -eq 'Jogador'){throw 'Escreva o seu nome antes de entrar.'}
            if(!$env:DIMAS_ONLINE_TESTE -or $env:DIMAS_ONLINE_SAVE){Assert-MpSave $b}
            $me.ready=$false;$me.go=0;$me.playing=$false;$me.opened=[datetime]::UtcNow
            if($q.folder){
                $c=Find-City ([string]$q.folder);$open=Get-MpHost $b
                if($open -and $open.folder -ne $c.folder){throw 'Só um servidor fica aberto por vez neste PC. Feche o outro primeiro.'}
                Select-MpCity $b $c.folder;Start-MpRoom $b 'criar' $n
            }else{Start-MpRoom $b 'entrar' $n ([string]$q.code)}
            return @{}
        }
        'leave'{if(Test-Game){throw 'Feche o jogo para sair do servidor.'};Stop-MpRoom $b;$me.ready=$false;$me.playing=$false;$me.since=[datetime]::MinValue;return @{}}
        'ready'{
            if(Test-Game){throw 'O jogo já está aberto.'}
            if(!(Get-MpStatus $b).canReady){throw 'O servidor ainda está preparando a sua entrada.'}
            $me.ready=[bool]$q.on;Set-MpReady $b ([int]$me.ready);return @{}
        }
        'create'{$d=New-MpCity $b '' (Read-Form $q);return @{folder=$d}}
        'configure'{$c=Find-City ([string]$q.folder);Write-MpConfig $c.folder (Read-Form $q);return @{open=$c.open}}
        'close'{Stop-MpRoom $b;Stop-MpHost $b;$me.since=[datetime]::MinValue;return @{}}
        'forget'{
            if($q.folder){Remove-MpCity $b (Find-City ([string]$q.folder)).folder}else{Remove-MpVisit $b ([string]$q.code)}
            return @{}
        }
        'update'{
            # O painel é quem baixa, confere a assinatura e troca os arquivos. Depois ele volta para a cidade.
            Save-MpReturn $b;Stop-MpRoom $b
            if(!$env:DIMAS_ONLINE_TESTE){Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -WindowStyle Hidden -WorkingDirectory $b -ArgumentList "-NoProfile -STA -ExecutionPolicy RemoteSigned -File `"$b\Menu.ps1`""}
            return @{}
        }
        'diagnose'{
            $r=Get-RpStatus $b;$log=''
            try{$h=Get-MpServer $b;$log=(@([IO.File]::ReadAllLines("$h\registro.txt"))|Select-Object -Last 12) -join "`n"}catch{}
            # Código e endereço não saem no diagnóstico: ele é feito para ser copiado e mandado.
            $log=$log -replace '[A-HJ-NP-Z2-9]{4}(-[A-HJ-NP-Z2-9]{4}){3}','(código oculto)' -replace '\b\d{1,3}(\.\d{1,3}){3}\b','(endereço oculto)'
            return @{version=(Get-MpVersion $b);engine=$r.engine;parts=$r.parts;note=$r.partsNote;list=$me.found.online;host=[bool](Get-MpHost $b);game=(Test-Game);log=$log}
        }
        default{throw 'Pedido desconhecido.'}
    }
}
while($null -ne ($line=[Console]::In.ReadLine())){
    if(!$line.Trim()){continue}
    $id=0
    try{
        if($line.Length -gt 4096){throw 'Pedido grande demais.'}
        $q=$line|ConvertFrom-Json;$id=[int]$q.id
        $out=@{id=$id;ok=$true;data=(Invoke-Ask $q)}
    }catch{$out=@{id=$id;ok=$false;error=$_.Exception.Message}}
    [Console]::Out.WriteLine((ConvertTo-Json $out -Compress -Depth 6));[Console]::Out.Flush()
}
