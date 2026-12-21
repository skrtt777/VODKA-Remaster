$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Mouse.ps1"
function Check($condition,[string]$why){if(!$condition){throw $why}}
$root=Join-Path ([IO.Path]::GetTempPath()) ('Dimas-Mouse-'+[guid]::NewGuid().ToString('N'))
try{
    foreach($dir in 'runtime','Padrao'){[void][IO.Directory]::CreateDirectory("$root\$dir")}
    $file="$root\runtime\bindings.ini"
    $mark="$root\.dimas-mouse"
    Copy-Item -LiteralPath "$repo\Padrao\bindings.ini" -Destination "$root\Padrao\bindings.ini"
    $factory=[IO.File]::ReadAllText("$root\Padrao\bindings.ini").Replace("`r`n","`n")
    Check ($factory -cmatch '(?m)^InvertY = 0$') 'Padrão novo'
    foreach($end in "`r`n","`n"){
        $normal=$factory.Replace("`n",$end)
        $old=$normal.Replace('InvertY = 0','InvertY = 1')
        [IO.File]::WriteAllText($file,$old)
        Check ((Initialize-DimasMouse $root) -eq $false) 'Correção do padrão antigo'
        Check ([IO.File]::ReadAllText($file) -ceq $normal) 'Manter quebras e outros comandos'
        Write-DimasMouse (Read-DimasMouse $root) $true
        Check ((Initialize-DimasMouse $root) -eq $true) 'Respeitar inversão escolhida depois'
        Check ([IO.File]::ReadAllText($file) -ceq $old) 'Volta exata ao estado invertido'
        [IO.File]::Delete($mark)
    }
    [IO.File]::WriteAllText($file,$factory)
    Check (!(Initialize-DimasMouse $root) -and [IO.File]::Exists($mark)) 'Nova instalação'
    [IO.File]::Delete($mark)
    $custom=$old.Replace('0.0015','0.0019')
    [IO.File]::WriteAllText($file,$custom)
    Check ((Initialize-DimasMouse $root) -and [IO.File]::ReadAllText($file) -ceq $custom) 'Personalizado preservado'
    $edited="iNvErTy = on    # opções`r`nMeuAtalho = ç`n"
    [IO.File]::WriteAllText($file,$edited,[Text.UTF8Encoding]::new($true))
    Write-DimasMouse (Read-DimasMouse $root) $false
    Check ([IO.File]::ReadAllText($file) -ceq $edited.Replace('= on','= 0') -and [IO.File]::ReadAllBytes($file)[0] -eq 239) 'Alteração manual com comentário e BOM'
    $prev=Read-DimasMouse $root
    [IO.File]::AppendAllText($file,"A = L`n")
    $blocked=$false
    try{Write-DimasMouse $prev $true}catch{$blocked=$true}
    Check ($blocked -and [IO.File]::ReadAllText($file).Contains('A = L')) 'Edição concorrente'
    foreach($bad in 'InvertY = 7','Sensitivity = 1',"InvertY = 1`nInvertY = 0","InvertY = 1`nINVERTY = comando",''){
        [IO.File]::WriteAllText($file,$bad)
        $blocked=$false
        try{$null=Read-DimasMouse $root}catch{$blocked=$true}
        Check ($blocked -and [IO.File]::ReadAllText($file) -ceq $bad) 'Arquivo inválido preservado'
    }
    Check (!(Get-ChildItem -LiteralPath "$root\runtime" -Filter '*.tmp')) 'Arquivo provisório removido'
    'Mouse • instalação, atualização, personalização, reversão, concorrência e arquivos inválidos OK'
}finally{
    if([IO.Directory]::Exists($root) -and [IO.Path]::GetDirectoryName($root) -eq [IO.Path]::GetTempPath().TrimEnd('\') -and [IO.Path]::GetFileName($root) -match '^Dimas-Mouse-[a-f0-9]{32}$'){
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}
