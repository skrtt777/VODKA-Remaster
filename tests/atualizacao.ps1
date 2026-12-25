# Exercita o atualizador real com o mesmo índice assinado e um transporte em disco.
param([string]$Anterior,[switch]$Online)
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
function Check($ok,[string]$msg){if(!$ok){throw $msg}}
function Reject([scriptblock]$action,[string]$msg){try{& $action}catch{Write-Host "Recusado • $msg";return};throw "Aceitou $msg"}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Update-'+[guid]::NewGuid().ToString('N'))
try{
    if($Anterior){
        $fake="$base-jogo"
        [void][IO.Directory]::CreateDirectory($fake)
        $marker=Join-Path $fake 'game_scarlett_master.exe'
        [IO.File]::WriteAllText($marker,'Marcador de teste. Nunca executado.')
        try{& "$Anterior\Instalar.ps1" -Destino $base -Jogo $marker -Teste}
        finally{[IO.File]::Delete($marker);[IO.Directory]::Delete($fake,$false)}
    }else{
        [void][IO.Directory]::CreateDirectory($base)
        Write-LocalText "$base\versao.txt" '0.5.6'
        Copy-Item "$repo\assinatura.pub" $base
    }
    $installedVersion=[IO.File]::ReadAllText("$base\versao.txt").Trim()
    $fromBeta=$Anterior -and [version]$installedVersion -ge [version]'0.9.0'
    $updater=if($fromBeta){"$base\Atualizar.ps1"}else{"$repo\Atualizar.ps1"}
    $protected='Backups\Progresso\preferencia.txt','Perfis\pessoal.json','favoritos.json','resultados\20261221-100000-001-modo1.exit','runtime\data\7952987A\saves\teste','runtime\data\7952987A\settings.ini','runtime\bindings.ini','preferencias.json','Mods\meu.asi','Mods\selecionados.json','mods-ativos.txt','Perfis\teste.json','Backups\Progresso\20261221-100000-aa21234567\saves\reserva','runtime\data\7952987A\storage\local','jogo.txt'
    $protected+='.dimas-aviso','Componentes\RTX\escolha.txt','Componentes\RTX\exemplo\LICENSE.md','Componentes\NVIDIA\perfil.txt'
    foreach($f in $protected){Write-LocalText "$base\$f" "preservar-$f"}
    $index=Join-Path $repo 'atualizacao.json'
    $installer=Join-Path $repo 'Dimas-Vodka.exe'
    $version=[IO.File]::ReadAllText("$repo\versao.txt").Trim()
    $source=[IO.File]::ReadAllText($updater)
    $script:fixture=@{exe=$installer;index=$index;fail=''}
    $transport=@"
function Read-Remote([string]`$url,[long]`$start=-1,[long]`$count=0,[long]`$total=0){
    if(`$start -lt 0){
        `$buf=[IO.File]::ReadAllBytes(`$fixture.index)
        if(`$fixture.fail -eq 'index'){`$envlp=[Text.Encoding]::ASCII.GetString(`$buf)|ConvertFrom-Json;`$envlp.data='e30=';`$buf=[Text.Encoding]::ASCII.GetBytes((`$envlp|ConvertTo-Json))}
        return [IO.MemoryStream]::new(`$buf)
    }
    `$inputFile=[IO.File]::OpenRead(`$fixture.exe)
    try{
        if(`$inputFile.Length -ne `$total){throw 'Tamanho'}
        `$inputFile.Position=`$start
        `$buf=[byte[]]::new(`$count)
        if(`$inputFile.Read(`$buf,0,`$count) -ne `$count){throw 'Incompleto'}
        if(`$fixture.fail -eq 'payload'){`$buf[0]=`$buf[0] -bxor 22}
        if(`$fixture.fail -eq 'cancel' -and `$Progresso.received -gt 0){throw 'Interrupção simulada'}
        `$Progresso.received+=`$count
        return [IO.MemoryStream]::new(`$buf)
    }finally{`$inputFile.Dispose()}
}
"@
    $scriptFile="$base\simular.ps1"
    $code=$source.Substring(0,$source.IndexOf('function Read-Remote'))+$transport+"`n"+$source.Substring($source.IndexOf('function Read-Index'))
    if(!$fromBeta){Copy-Item "$repo\Transacao.ps1","$repo\Conta.ps1" $base}
    [IO.File]::WriteAllText($scriptFile,$code,[Text.UTF8Encoding]::new($true))
    $result=& $scriptFile
    Check ($result.available -and $result.version -eq $version) 'A versão beta não foi identificada'
    foreach($kind in 'index','cancel','payload'){
        $fixture.fail=$kind
        Reject {& $scriptFile -Instalar $version} $kind
        Check ([IO.File]::ReadAllText("$base\versao.txt").Trim() -eq $installedVersion) 'Alterou versão após falha'
    }
    $fixture.fail=''
    if($Online){Copy-Item -LiteralPath $updater -Destination $scriptFile}
    $progress=@{total=0;received=0;installing=$false}
    $installed=& $scriptFile -Instalar $version -Progresso $progress
    Check ($installed.version -eq $version -and $installed.bytes -eq $progress.total) 'Migração incompleta'
    Check ((Resume-LocalWrite $base) -eq 'opening') 'Estado de verificação'
    Complete-LocalWrite $base
    $verified=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(([IO.File]::ReadAllText($index)|ConvertFrom-Json).data))|ConvertFrom-Json
    foreach($f in $verified.files){Check ((Get-LocalHash "$base\$($f.path)") -eq $f.sha) "Hash de $($f.path)"}
    foreach($f in $protected){Check ([IO.File]::ReadAllText("$base\$f") -ceq "preservar-$f") "Perda de $f"}
    Reject {& $scriptFile -Instalar '0.5.5'} 'downgrade'
    "Migração OK • $($installed.count) arquivos • $($installed.bytes) bytes • $($protected.Count) arquivos pessoais intactos"
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetFileName($base) -match '^DV-Update-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
