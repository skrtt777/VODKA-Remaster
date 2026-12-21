# Somente para o ensaio sem rede de tests/canal.ps1.
function Read-Remote([string]$url,[long]$start=-1,[long]$count=0,[long]$total=0){
    if($start -lt 0){
        if(!$url.EndsWith("/$($localTransport.branch)/atualizacao.json")){throw 'Canal inesperado no teste'}
        $buf=[IO.File]::ReadAllBytes("$($localTransport.directory)\atualizacao.json")
        if($localTransport.fail -eq 'index'){
            $envlp=[Text.Encoding]::ASCII.GetString($buf)|ConvertFrom-Json
            $envlp.data='e30='
            $buf=[Text.Encoding]::ASCII.GetBytes(($envlp|ConvertTo-Json))
        }
        return [IO.MemoryStream]::new($buf)
    }
    if(!$url.EndsWith("/v$($localTransport.tag)/Dimas-Vodka.exe")){throw 'Tag inesperada no teste'}
    $inputFile=[IO.File]::OpenRead("$($localTransport.directory)\Dimas-Vodka.exe")
    try{
        if($inputFile.Length -ne $total){throw 'Tamanho'}
        $inputFile.Position=$start
        $buf=[byte[]]::new($count)
        if($inputFile.Read($buf,0,$count) -ne $count){throw 'Trecho incompleto'}
        if($localTransport.fail -eq 'payload' -or ($localTransport.fail -eq 'setup' -and $start -eq $localTransport.setup)){
            [Array]::Clear($buf,0,$count)
        }
        if($localTransport.fail -eq 'cancel'){$Progresso.cancel=$true}
        $Progresso.received+=$count
        return [IO.MemoryStream]::new($buf)
    }finally{$inputFile.Dispose()}
}
