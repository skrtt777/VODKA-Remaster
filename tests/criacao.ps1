# O empacotador local não deve precisar de credenciais ou alterar o mod original.
$ErrorActionPreference='Stop'
$repo=Split-Path $PSScriptRoot -Parent
. "$repo\Transacao.ps1"
. "$repo\Pacotes.ps1"
. "$repo\Catalogo.ps1"
function Assert-Test($ok,$why){if(!$ok){throw $why}}
function Reject-ModBuild($why){
    try{& "$repo\Criar-Catalogo.ps1" -Pasta $src -Destino $dest|Out-Null}catch{
        if($_.Exception.Message -notmatch $why){throw}
        return
    }
    throw 'Aceitou um pacote inválido.'
}
$tmp=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$base=Join-Path $tmp ('DV-LocalPkg-'+[guid]::NewGuid().ToString('N'))
try{
    $src=Join-Path $base 'Meu tema'
    $dest=Join-Path $base 'Pacotes para testar'
    $version=[IO.File]::ReadAllText("$repo\versao.txt").Trim()
    Copy-Item "$repo\Pacotes\dimas-ciano\1.0.0" $src -Recurse
    $indexBefore=Get-LocalHash "$repo\Catalogo\indice.json"
    $ref=& "$repo\Criar-Catalogo.ps1" -Pasta $src -Destino $dest
    Assert-Test ($ref.sha256 -ceq (Get-LocalHash "$repo\Catalogo\dimas-ciano-1.0.0.zip")) 'Saída diferente do exemplo de referência'
    $meta=Read-ModJson "$src\mod.json"
    $meta.id='exemplo-luz'
    $meta.name='Luz da noite'
    Write-LocalText "$src\mod.json" ($meta|ConvertTo-Json -Depth 8)
    $original=Get-LocalHash "$src\mod.json"
    Write-LocalText "$src\dados.json" '{"hudTheme":"#6458AE"}'
    $data=Get-LocalHash "$src\dados.json"
    Write-LocalText "$src\omitir.txt" 'Não embarcar'
    $res=& "$repo\Criar-Catalogo.ps1" -Pasta $src -Destino $dest
    $rebuilt=& "$repo\Criar-Catalogo.ps1" -Pasta $src -Destino $dest
    Assert-Test ($res.sha256 -ceq $rebuilt.sha256 -and $res.bytes -gt 0) 'O ZIP mudou entre execuções'
    Assert-Test ((Get-LocalHash "$src\mod.json") -ceq $original -and (Get-LocalHash "$src\dados.json") -ceq $data) 'Originais modificados'
    $pkg=Expand-DataPackage $res.arquivo "$base\aberto" $version
    Assert-Test ($pkg.Id -ceq $meta.id -and $pkg.Data.hudTheme -ceq '#6458AE' -and !(Test-Path "$base\aberto\omitir.txt")) 'Pacote com conteúdo inesperado'
    Write-LocalText "$src\dados.json" '{"hudTheme":"#6789AB"}'
    Reject-ModBuild 'Mude a versão'
    Assert-Test ((Get-LocalHash $res.arquivo) -ceq $res.sha256) 'Substituição indevida de pacote publicado'
    Write-LocalText "$src\dados.json" '{"teste":true}'
    Reject-ModBuild 'Ação desconhecida'
    $meta.files[0].path='../dados.json'
    Write-LocalText "$src\mod.json" ($meta|ConvertTo-Json -Depth 8)
    Reject-ModBuild 'Liste apenas'
    Assert-Test ((Get-LocalHash "$repo\Catalogo\indice.json") -ceq $indexBefore) 'Índice alterado sem autorização'
    'Criação de mod • ZIP reproduzível, manifesto corrigido em cópia e originais intactos'
}finally{
    if([IO.Directory]::Exists($base) -and [IO.Path]::GetDirectoryName($base) -eq $tmp.TrimEnd('\') -and
        [IO.Path]::GetFileName($base) -match '^DV-LocalPkg-[0-9a-f]{32}$' -and
        !([IO.File]::GetAttributes($base) -band [IO.FileAttributes]::ReparsePoint)){
        Remove-Item -LiteralPath $base -Recurse -Force
    }
}
