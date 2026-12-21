$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Progresso.ps1"
function Confirm-TestState($ok,[string]$text){if(!$ok){throw $text}}
function Confirm-Refusal([scriptblock]$run,[string]$text){try{& $run |Out-Null}catch{return};throw "Não recusou $text"}
$root=Join-Path ([IO.Path]::GetTempPath()) ('DV-Progress-'+[guid]::NewGuid().ToString('N'))
try{
    $live=Get-LocalPath $root 'runtime/data/7952987A'
    [void][IO.Directory]::CreateDirectory("$live\saves")
    Write-LocalText "$live\settings.ini" 'perfil'
    Write-LocalText "$root\Mods\exemplo.txt" 'mod'
    Confirm-Refusal {Invoke-ProgressAction $root save} 'cópia vazia'
    Confirm-TestState (!(New-ProgressBackup $root -IfChanged)) 'Nova campanha com mod'
    $save='saves/jogador/slot~abc/v10/manifest'
    $config='storage/perfil/config.xml'
    Write-LocalText "$live\$save" 'antes'
    Write-LocalText "$live\$config" 'dados 1'
    $lock=Lock-Local $root
    try{Confirm-Refusal {Invoke-ProgressAction $root save} 'outra janela'}finally{$lock.Dispose()}
    $old=Get-ProgressTree $live
    $id=Invoke-ProgressAction $root save
    $path=Get-ProgressFolder $root $id
    Confirm-TestState ($id -eq (New-ProgressBackup $root -IfChanged)) 'Duplicou cópia automática'
    Confirm-TestState ((Get-ProgressList $root).id -eq $id) 'Listagem'
    Confirm-Refusal {Invoke-ProgressAction $root restore '../runtime'} 'travessia'
    Write-LocalText "$path\$save" 'alterado'
    Confirm-Refusal {Invoke-ProgressAction $root restore $id} 'cópia modificada'
    Write-LocalText "$path\$save" 'antes'
    Write-LocalText "$live\$save" 'depois'
    Write-LocalText "$live\$config" 'dados 2'
    Write-LocalText "$live\saves\outro\objeto" 'novo'
    $now=Get-ProgressTree $live
    $restoreId=Invoke-ProgressAction $root restore $id
    Confirm-TestState ((Get-ProgressTree $live).text -ceq $old.text) 'Restauração do progresso'
    $restoreDir=Get-ProgressFolder $root $restoreId
    Confirm-TestState ((Get-ProgressTree $restoreDir).text -ceq $now.text) 'Não preservou o atual'
    Confirm-TestState ((Test-ProgressMatch $restoreDir $now.text)) 'Cópia da versão substituída'
    [void](Invoke-ProgressAction $root restore $restoreId)
    Confirm-TestState ((Get-ProgressTree $live).text -ceq $now.text) 'Volta ao estado atual'
    Confirm-TestState (Test-AutoProgress $root) 'Proteção desativada por padrão'
    Set-AutoProgress $root $false
    Confirm-TestState (!(Test-AutoProgress $root)) 'Preferência manual não foi salva'
    Write-LocalText "$live\$config" 'novo capítulo'
    $beforeCount=@(Get-ProgressList $root).Count
    Confirm-TestState (!(Protect-Campaign $root $false)) 'Preferência manual ignorada'
    Confirm-TestState (@(Get-ProgressList $root).Count -eq $beforeCount) 'Cópia criada em modo manual'
    $protected=Protect-Campaign $root $true
    Confirm-TestState ($protected -and (Test-ProgressMatch (Get-ProgressFolder $root $protected) (Get-ProgressTree $live).text)) 'Mod nativo sem cópia'
    Set-AutoProgress $root $true
    Confirm-TestState ((Protect-Campaign $root $false) -eq $protected) 'Duplicou cópia sem mudança'
    Write-LocalText "$live\$config" 'outro capítulo'
    Confirm-TestState ((Protect-Campaign $root $false) -ne $protected) 'Faltou cópia sem mods'
    Write-LocalText "$live\$config" 'dados 2'
    # As datas precisam apontar para a última versão completa de cada slot.
    $slot='SARC0~e3f11a6730fd3732'
    $dir=Get-LocalPath $live "saves/jogador/$slot"
    $valid=[byte[]]([BitConverter]::GetBytes([int]5)+[Text.Encoding]::UTF8.GetBytes('SARC0')+[BitConverter]::GetBytes([int]0)+[BitConverter]::GetBytes([int]4)+[Text.Encoding]::UTF8.GetBytes('save'))
    function Write-FakeArchive([string]$version,[int]$minute){
        $path=Get-LocalPath $dir $version
        Write-LocalText "$path\0" 'capítulo'
        [IO.File]::WriteAllBytes("$path\blobs",[BitConverter]::GetBytes([int]1))
        [IO.File]::WriteAllBytes("$path\manifest",$valid)
        [IO.File]::SetLastWriteTime("$path\manifest",([datetime]::Today.AddMinutes($minute)))
    }
    Write-FakeArchive 'v1.new' 46
    Write-FakeArchive 'v04' 50
    Confirm-TestState (!(Get-LastCampaignWrite $live)) 'Gravação ainda não publicada'
    Write-FakeArchive 'v9' 30
    Write-FakeArchive 'v10' 23
    Confirm-TestState ((Get-LastCampaignWrite $live).Minute -eq 23) 'Versão mais recente no slot'
    Write-FakeArchive 'v11' 40
    [IO.File]::Delete("$dir\v11\0")
    Confirm-TestState ((Get-LastCampaignWrite $live).Minute -eq 23) 'Arquivo ausente em versão nova'
    [IO.File]::WriteAllBytes("$dir\v10\blobs",[BitConverter]::GetBytes([int]2))
    Confirm-TestState ((Get-LastCampaignWrite $live).Minute -eq 30) 'Contagem de arquivos incorreta'
    [IO.File]::Delete("$dir\v9\blobs")
    Confirm-TestState ((Get-LastCampaignWrite $live).Minute -eq 30) 'Versão legada sem contagem'
    Confirm-TestState (!(Test-ArchiveRecord "$dir\v9" 'SARC0~0000000000000000')) 'Pasta diferente do manifesto'
    [IO.File]::WriteAllBytes("$dir\v9\manifest",[byte[]]$valid[0..($valid.Length-2)])
    Confirm-TestState (!(Get-LastCampaignWrite $live)) 'Manifesto truncado'
    $now=Get-ProgressTree $live
    $marker=Get-LocalPath $root 'Backups/Progresso/.troca'
    foreach($stop in 0..4){
        $uid=New-ProgressId
        $before=Get-ProgressFolder $root $uid
        $stage=Get-LocalPath $root "Backups/Progresso/.nova-$uid"
        [void][IO.Directory]::CreateDirectory($before)
        Copy-ProgressTree $path $stage $old
        Write-LocalText $marker $uid
        $step=0
        foreach($sub in 'saves','storage'){
            if($step++ -lt $stop){[IO.Directory]::Move((Get-LocalPath $live $sub),(Get-LocalPath $before $sub))}
            if($step++ -lt $stop){[IO.Directory]::Move((Get-LocalPath $stage $sub),(Get-LocalPath $live $sub))}
        }
        Invoke-ProgressAction $root recover
        Invoke-ProgressAction $root recover
        Confirm-TestState ((Get-ProgressTree $live).text -ceq $now.text -and ![IO.File]::Exists($marker)) "Interrupção $stop"
    }
    Write-LocalText $marker '../../pasta'
    Confirm-Refusal {Invoke-ProgressAction $root recover} 'registro inválido'
    Confirm-TestState ([IO.File]::ReadAllText("$live\settings.ini") -ceq 'perfil' -and [IO.File]::ReadAllText("$root\Mods\exemplo.txt") -ceq 'mod') 'Outros arquivos alterados'
    'Progresso, reversão, integridade, concorrência e 5 interrupções OK'
}finally{
    $safe=[IO.Path]::GetFullPath($root)
    if([IO.Directory]::Exists($safe) -and [IO.Path]::GetDirectoryName($safe) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($safe) -match '^DV-Progress-[0-9a-f]{32}$'){
        Remove-Item -LiteralPath $safe -Recurse -Force
    }
}
