# Exige o conteúdo de --fontes da 0.5.5, 0.5.6, 0.5.7, 0.5.8 ou 0.5.9, o pacote assinado local e o índice da beta.
# -Online usa os dois atualizadores distribuídos, sem trocar o transporte nos caminhos de sucesso.
param(
    [Parameter(Mandatory)][string]$Anterior,
    [Parameter(Mandatory)][string]$BetaDir,
    [switch]$Online,[switch]$OnlineBeta,[switch]$Captura
)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
$BetaDir=(Resolve-Path -LiteralPath $BetaDir).Path
$oldLocal=$env:LOCALAPPDATA
$tmp=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$sandbox=Join-Path $tmp ('DV-Canal-'+[guid]::NewGuid().ToString('N'))
$main=Join-Path $sandbox 'Principal'
$destination=Join-Path $sandbox 'VODKA-Remaster-Beta'
function Check($value,[string]$msg){if(!$value){throw $msg}}
function Reject([scriptblock]$action,[string]$name,[string]$pattern){
    try{& $action|Out-Null}catch{
        if($_.Exception.Message -notmatch $pattern){throw}
        Write-Host "Recusado • $name"
        return
    }
    throw "Aceitou $name"
}
function Read-LocalIndex($dir){
    $envlp=[IO.File]::ReadAllText("$dir\atualizacao.json")|ConvertFrom-Json
    return [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($envlp.data))|ConvertFrom-Json
}
function Compare-Program($dir,$idx){
    foreach($f in $idx.files){
        Check ((Get-FileHash -LiteralPath "$dir\$($f.path)").Hash -eq $f.sha) "Pacote divergente em $($f.path)"
    }
}
function Transport-Script{
    $source=[IO.File]::ReadAllText("$main\Atualizar.ps1")
    $stub=[IO.File]::ReadAllText("$PSScriptRoot\transporte.ps1")
    $code=$source.Substring(0,$source.IndexOf('function Read-Remote'))+$stub+"`n"+$source.Substring($source.IndexOf('function Read-Index'))
    [IO.File]::WriteAllText("$main\simular.ps1",$code,[Text.UTF8Encoding]::new($true))
}
function Invoke-WindowJob($program,[hashtable]$arguments){
    $job=[PowerShell]::Create()
    try{
        $job.Runspace=[RunspaceFactory]::CreateRunspace()
        $job.Runspace.ApartmentState='MTA'
        $job.Runspace.Open()
        $job.Runspace.SessionStateProxy.SetVariable('localTransport',$localTransport)
        [void]$job.AddCommand($program)
        foreach($key in $arguments.Keys){[void]$job.AddParameter($key,$arguments[$key])}
        $handle=$job.BeginInvoke()
        $response=$job.EndInvoke($handle)
        Check (!$job.HadErrors -and $response.Count -eq 1) "O botão recebeu $($response.Count) respostas. Erros $($job.Streams.Error)"
        return $response[0]
    }finally{
        if($job.Runspace){$job.Runspace.Dispose()}
        $job.Dispose()
    }
}
function Write-TestData($name,$value){
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($name))
    [IO.File]::WriteAllText($name,$value)
}
function Compare-User{
    foreach($name in $keep.Keys){
        Check ([IO.File]::ReadAllText("$main\$name") -ceq $keep[$name]) "Alterou $name"
    }
}
function Check-Cleanup{
    Check (!(Test-Path -LiteralPath $destination)) 'Beta parcial'
    Check (!@(Get-ChildItem -LiteralPath $sandbox -Force|Where-Object Name -match '^\.dimas-beta-|^VODKA-Remaster-Beta\.tmp-').Count) 'Preparação pendente'
    Compare-User
}
try{
    if(Get-Process vodka,Painel -ErrorAction SilentlyContinue){throw 'Feche o jogo e o F4 para o ensaio.'}
    $env:LOCALAPPDATA=$sandbox
    $game="$sandbox\Jogo local\game_scarlett_master.exe"
    Write-TestData $game 'Marcador, nenhum jogo é executado.'
    & "$Anterior\Instalar.ps1" -Destino $main -Jogo $game -Teste
    $previous=[IO.File]::ReadAllText("$main\versao.txt").Trim()
    Check ($previous -cin '0.5.5','0.5.6','0.5.7','0.5.8','0.5.9') 'Origem errada'
    $current=Read-LocalIndex $repo
    $betaIndex=Read-LocalIndex $BetaDir
    $keep=@{'jogo.txt'=$game}
    $data='runtime\data\7952987A'
    $slots=@("$data\saves\slot01\campanha","$data\storage\perfil")
    foreach($name in $slots+@("$data\settings.ini",'runtime\bindings.ini','preferencias.json','Mods\local.asi','Backups\teste','resultados\partida.json','mods-ativos.txt')){
        $keep[$name]='preservar '+$name
        Write-TestData "$main\$name" $keep[$name]
    }
    $script:localTransport=@{directory=$repo;branch='main';tag=$current.version;fail=''}
    Transport-Script
    $file=if($Online){"$main\Atualizar.ps1"}else{"$main\simular.ps1"}
    $available=Invoke-WindowJob $file @{}
    Check ($available.available -and $available.version -eq $current.version) 'Atualização ausente'
    $p=[hashtable]::Synchronized(@{total=0;received=0;installing=$false;cancel=$false})
    $ok=Invoke-WindowJob $file @{Instalar=$current.version;Progresso=$p}
    Check ($ok.version -eq $current.version -and $ok.bytes -eq $p.total -and $p.total -gt 0) 'Atualização incompleta'
    Compare-Program $main $current
    Check ([IO.File]::Exists("$main\Aviso.ps1") -and !(Test-Path "$main\.dimas-aviso")) 'O atualizador não pode confirmar o aviso por conta própria'
    Compare-User
    "Principal $previous → $($ok.version) conferida • $($ok.count) arquivos • $($ok.bytes) bytes"
    if($Captura){
        foreach($name in 'preferencias.json','runtime\bindings.ini',"$data\settings.ini",'mods-ativos.txt'){
            $keep[$name]=[IO.File]::ReadAllText("$main\$name")
            if($name.EndsWith('.ini')){
                [IO.File]::Copy("$main\Padrao\$([IO.Path]::GetFileName($name))","$main\$name",$true)
            }else{[IO.File]::Delete("$main\$name")}
        }
        try{
            & "$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -File "$main\Menu.ps1" -Teste
            if($LASTEXITCODE){throw 'Painel principal'}
            [IO.File]::Copy("$main\teste.png","$repo\teste.png",$true)
        }finally{
            foreach($name in $keep.Keys){Write-TestData "$main\$name" $keep[$name]}
        }
    }
    Transport-Script
    $localTransport.branch='beta'
    $localTransport.tag="$($betaIndex.version)-beta"
    Reject {& "$main\simular.ps1" -Beta -TesteBeta} 'índice do canal principal' 'Canal de atualização'
    $localTransport.directory=$BetaDir
    $localTransport.setup=$betaIndex.installer.offset
    foreach($case in @(
        @('index','Assinatura inválida'),
        @('cancel','cancelada'),
        @('payload','inválid|validar|invalid|corromp|Read'),
        @('setup','inválid|validar|invalid|corromp|Read')
    )){
        $localTransport.fail=$case[0]
        Reject {& "$main\simular.ps1" -Beta -TesteBeta -CopiarProgresso} $case[0] $case[1]
        Check-Cleanup
    }
    $localTransport.fail=''
    [IO.File]::WriteAllText("$main\jogo.txt","$sandbox\ausente")
    Reject {& "$main\simular.ps1" -Beta -TesteBeta} 'jogo ausente' 'Localize o jogo'
    [IO.File]::WriteAllText("$main\jogo.txt",$game)
    Check-Cleanup
    $file=if($Online -or $OnlineBeta){"$main\Atualizar.ps1"}else{"$main\simular.ps1"}
    $p=[hashtable]::Synchronized(@{total=0;received=0;installing=$false;cancel=$false})
    $res=Invoke-WindowJob $file @{Beta=$true;TesteBeta=$true;CopiarProgresso=$true;Progresso=$p}
    Check ($res.folder -eq $destination -and $res.version -ceq $betaIndex.version) 'Beta incorreta'
    Check ($res.copied+$res.downloaded -eq $betaIndex.files.Count -and $res.copied -gt 0 -and $res.bytes -eq $p.total -and $p.total -gt 0) 'Transferência beta incorreta'
    Compare-Program $destination $betaIndex
    foreach($name in $slots+@('jogo.txt')){
        Check ([IO.File]::ReadAllText("$destination\$name") -ceq $keep[$name]) "Faltou $name"
    }
    foreach($name in 'preferencias.json','Mods\local.asi','Backups\teste','resultados\partida.json','mods-ativos.txt'){
        Check (!(Test-Path -LiteralPath "$destination\$name")) "Copiou $name para a beta"
    }
    foreach($name in "$data\settings.ini",'runtime\bindings.ini'){
        $factory="$destination\Padrao\$([IO.Path]::GetFileName($name))"
        Check ((Get-FileHash -LiteralPath "$destination\$name").Hash -eq (Get-FileHash -LiteralPath $factory).Hash) "Misturou $name"
    }
    Write-TestData "$destination\$($slots[0])" 'outra campanha'
    Reject {& "$main\simular.ps1" -Beta -TesteBeta} 'beta existente' 'já existe'
    Check ([IO.File]::ReadAllText("$destination\$($slots[0])") -ceq 'outra campanha') 'Substituiu beta'
    Compare-User
    Compare-Program $main $current
    Check ([IO.File]::Exists("$main\Aviso.ps1") -and !(Test-Path "$main\.dimas-aviso")) 'O atualizador não pode confirmar o aviso por conta própria'
    "Beta $($res.version) • $($res.copied) reaproveitados • $($res.downloaded) baixados e instalador • $($res.bytes) bytes • $($keep.Count) originais intactos"
    $env:LOCALAPPDATA="$sandbox\outro"
    [void][IO.Directory]::CreateDirectory($env:LOCALAPPDATA)
    $new=& "$main\simular.ps1" -Beta -TesteBeta
    Check ($new.folder -eq "$sandbox\outro\VODKA-Remaster-Beta") 'Destino novo'
    foreach($name in $slots){Check (!(Test-Path -LiteralPath "$($new.folder)\$name")) 'Copiou sem consentimento'}
    Compare-User
    'Sem importação OK'
}finally{
    $env:LOCALAPPDATA=$oldLocal
    if([IO.Directory]::Exists($sandbox) -and [IO.Path]::GetDirectoryName($sandbox) -eq $tmp.TrimEnd('\') -and
        [IO.Path]::GetFileName($sandbox) -match '^DV-Canal-[0-9a-f]{32}$' -and
        !([IO.File]::GetAttributes($sandbox) -band [IO.FileAttributes]::ReparsePoint)){
        Remove-Item -LiteralPath $sandbox -Recurse -Force
    }
}
