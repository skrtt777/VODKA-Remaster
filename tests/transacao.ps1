$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
function Check($ok,$label){if(!$ok){throw $label}}
function Reject([scriptblock]$act,[string]$label){
    try{& $act}catch{return}
    throw "Aceitou $label"
}
$base=Join-Path ([IO.Path]::GetTempPath()) ('DV-Transactions-'+[guid]::NewGuid().ToString('N'))
try{
    $stage="$base\staging"
    $rows=@('Menu.ps1','Graficos.ps1','versao.txt')
    foreach($f in 'Menu.ps1','versao.txt','runtime\data\7952987A\saves\teste','preferencias.json','Mods\meu-mod.dll'){Write-LocalText "$base\$f" 'antes'}
    foreach($f in $rows){Write-LocalText "$stage\$f" 'depois'}
    Reject {Assert-FreeSpace $base 1PB} 'disco cheio'
    foreach($f in '../arquivo','a//b','foo/../../teste','foo./foo','a:b','COM1.txt','dir/NUL','/teste','foo\bar.'){
        Reject {Get-LocalPath $base $f} $f
    }
    foreach($f in 'preferencias.json','Mods/teste.dll','mods-ativos.txt','runtime/data/7952987A/saves/teste','runtime/bindings.ini'){
        Reject {Assert-ManagedPath 'package' $f} $f
    }
    $lock=Lock-Local $base
    try{Reject {Lock-Local $base} 'escrita concorrente'}finally{$lock.Dispose()}
    $file=[IO.File]::Open("$base\versao.txt",'Open','Read','Read')
    try{Reject {Start-LocalWrite $base $stage package $rows -WaitForOpen} 'arquivo em uso'}finally{$file.Dispose()}
    Check (([IO.File]::ReadAllText("$base\Menu.ps1")) -eq 'antes' -and ![IO.File]::Exists("$base\Graficos.ps1")) 'Falha ao reverter lote parcial'
    Check ((Resume-LocalWrite $base) -eq 'clean') 'Diário não removido'
    foreach($f in $rows){Write-LocalText "$stage\$f" 'depois'}
    Start-LocalWrite $base $stage package $rows -WaitForOpen
    Check ((Resume-LocalWrite $base) -eq 'opening') 'Primeiro boot'
    Defer-LocalOpen $base
    Check ((Get-PendingWrite $base).state -eq 'checking') 'Sair no aviso deve adiar a conferência'
    Check ((Resume-LocalWrite $base) -eq 'opening') 'Reabrir após sair no aviso deve reconferir e manter a atualização'
    Check ((Resume-LocalWrite $base) -eq 'restored') 'Boot interrompido'
    Check (([IO.File]::ReadAllText("$base\versao.txt")) -eq 'antes' -and ![IO.File]::Exists("$base\Graficos.ps1")) 'Versão antiga'
    foreach($f in $rows){Write-LocalText "$stage\$f" 'depois'}
    Start-LocalWrite $base $stage package $rows -WaitForOpen
    $doc=Get-PendingWrite $base
    $doc.state='writing'
    Write-LocalText "$base\.dimas-transaction.json" ($doc|ConvertTo-Json -Compress -Depth 4)
    Check ((Resume-LocalWrite $base) -eq 'restored') 'Queda durante escrita'
    foreach($f in $rows){Write-LocalText "$stage\$f" 'depois'}
    Start-LocalWrite $base $stage package $rows -WaitForOpen
    Check ((Resume-LocalWrite $base) -eq 'opening') 'Versão verificada'
    Complete-LocalWrite $base
    Check ((Resume-LocalWrite $base) -eq 'clean') 'Atualização concluída'
    foreach($f in 'runtime\data\7952987A\saves\teste','preferencias.json','Mods\meu-mod.dll'){Check (([IO.File]::ReadAllText("$base\$f")) -eq 'antes') $f}
    'Disco cheio, arquivo travado, concorrência, interrupções, reinício e preservação de dados OK'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetFileName($base) -match '^DV-Transactions-[0-9a-f]{32}$'){Remove-Item -LiteralPath $base -Recurse -Force}
}
