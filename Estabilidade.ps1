# Revisão sob demanda. Nenhum identificador local, horário, argumento de
# inicialização, nome de mod ou trecho do log entra no resumo compartilhado.
param([string]$Base,$Gpu)
. "$PSScriptRoot\Diagnostico.ps1"

function Get-CheckedRun([string]$root,[string]$id,[string]$current,[string]$version,$adapter){
    $path="$root\resultados\$id"
    $log=if($id -ceq $current){"$root\jogo.log"}else{"$path.log"}
    $item=[ordered]@{estado='incompleta';mods='desconhecidos';segundosValidos=0;registrada=$false}
    try{
        $source=[IO.FileInfo]::new("$path.json")
        if(!$source.Exists -or $source.Length -gt 64KB -or ($source.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'metadados'}
        $meta=[IO.File]::ReadAllText($source.FullName)|ConvertFrom-Json -ErrorAction Stop
        if($meta -isnot [pscustomobject]){throw 'metadados'}
        if($meta.version -cne $version -or $meta.gpu -ne $adapter.Name -or $meta.driver -ne $adapter.Driver){return}
        if($meta.tracking -ne 2 -or $meta.mods -isnot [bool] -or $meta.record -isnot [bool]){throw 'sessão sem acompanhamento'}
        $item.mods=if(!$meta.mods){'sem'}elseif($meta.referenceMods -is [bool] -and $meta.referenceMods){'referencia'}else{'outros'}
        $item.registrada=$meta.record
        foreach($p in @($log,"$path.ini","$path.csv","$path.console","$path.exit")){
            $file=[IO.FileInfo]::new($p)
            if($file.Exists -and ($file.Length -gt 128MB -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint))){throw 'tamanho ou redirecionamento'}
        }
        if(![IO.File]::Exists($log)){throw 'log'}
        $state=@{requireScene=$true}
        $rows=@(Read-SessionWindows $log "$path.csv" $meta.record $state)
        $run=Get-SessionSummary $root $id -windows $rows -state $state
        if(!$run){throw 'dados incompletos'}
        $item.saida=$run.codigoDeSaida
        $item.encerramento=$run.encerramento
        $item.filaConcluida=$run.filaDeSavesConcluida
        $item.gravacoes=$run.atividadeDeSaves.gravacoesDaCampanha
        $item.leituras=$run.atividadeDeSaves.leiturasDaCampanha
        if($run.encerramento -eq 'gravacao'){$item.estado='erro-save'}
        elseif($run.encerramento -eq 'erro'){$item.estado='falha'}
        elseif(!$run.encerramentoConfirmado){$item.estado='incompleta'}
        elseif($run.gpu -ne $adapter.Name -or $run.driver -ne $adapter.Driver){$item.estado='adaptador'}
        elseif($run.console -notin 'series-s','series-x' -or !$run.resolucaoSolicitada -or $run.resolucao -cne $run.resolucaoSolicitada){$item.estado='perfil'}
        elseif($run.lotesIncompletos){$item.estado='intervalos'}
        else{
            # Uma linha repetida, perdida ou fora de ordem não aumenta a duração.
            $index=0
            $seconds=0.0
            foreach($row in $rows){
                $index++
                if($row.GPU.batch -ne $index){$item.estado='sequencia';return [pscustomobject]$item}
                if($row.Valid -and $row.GPU.focus -eq 'active' -and $row.GPU.gameplay -eq 'playing'){$seconds+=$row.Seconds}
            }
            $item.segundosValidos=[int][math]::Floor($seconds)
            $item.estado=if($seconds -ge 30){'confirmada'}else{'curta'}
            $item.perfilAlteradoDuranteJogo=$run.perfilAlteradoDuranteJogo
            $item.modelo=$run.console
            $item.resolucao=$run.resolucao
            $item.cenario=$run.cenario
            $item.emPrimeiroPlano=$run.primeiroPlano
            $item.foraDaCampanha=$run.foraDaCampanha
            $item.cenaIndefinida=$run.cenaIndefinida
            $item.foraDeFoco=$run.segundoPlano+$run.focoIndefinido
            if($run.primeiroPlano){
                $item.usoDeCPU=$run.usoDeCPU
                $item.memoriaDeVideo=$run.memoriaDeVideo
                $item.fpsBase=$run.medianaFPS
                $item.fpsSaidaMotor=$run.medianaApresentados
                $item.p99ms=$run.medianaP99ms
                $item.gerados=$run.quadrosGeradosConfirmados
                $item.ampliador=$run.ultimaEmJogo.scale
                $item.gerador=$run.ultimaEmJogo.fg
                $item.reflex=$run.ultimaEmJogo.reflex
                $item.antiLag=$run.ultimaEmJogo.antilag
                $item.ajusteAutomatico=$run.ultimaEmJogo.fallback
            }
        }
    }catch{$item.estado='incompleta'}
    return [pscustomobject]$item
}

function Get-StabilityReport([string]$root,$adapter){
    $version=[IO.File]::ReadAllText("$root\versao.txt").Trim()
    if($version -cnotmatch '^[0-9]+\.[0-9]+\.[0-9]+$' -or $adapter.Name -cnotmatch '^(NVIDIA|AMD|Intel)[a-zA-Z0-9 .()_-]{1,82}$' -or $adapter.Driver -cnotmatch '^[0-9]+(?:\.[0-9]+){1,4}$'){throw 'A placa ou o driver não foi identificado.'}
    $current=Get-SessionId $root
    $paths=@(Get-ChildItem -LiteralPath "$root\resultados" -File -Filter '*-modo?.json' -ErrorAction SilentlyContinue |
        Where-Object {$_.BaseName -cmatch '^[0-9]{8}-[0-9]{6}-[0-9]{3}-modo[0-3]$'} |
        Sort-Object Name -Descending |Select-Object -First 30)
    $matchesList=@(foreach($p in $paths){Get-CheckedRun $root $p.BaseName $current $version $adapter})
    $chain=0;$maximum=0;$failures=0;$other=0;$clean=0;$mods=0
    # O relatório é exibido da mais recente à mais antiga. A sequência atual
    # é calculada em ordem cronológica, sem pular tentativas sem confirmação.
    for($i=$matchesList.Count-1;$i -ge 0;$i--){
        $item=$matchesList[$i]
        if($item.estado -ne 'confirmada'){
            $chain=0
            if($item.estado -in 'falha','erro-save'){$failures++}else{$other++}
            continue
        }
        $chain++
        $maximum=[math]::Max($maximum,$chain)
        if(!$item.registrada){continue}
        if($item.mods -eq 'sem'){$clean=[math]::Max($clean,$item.segundosValidos)}
        elseif($item.mods -eq 'referencia'){$mods=[math]::Max($mods,$item.segundosValidos)}
    }
    return [pscustomobject][ordered]@{
        tipo='Dimas-Vodka-estabilidade-1'
        versao=$version
        gpu=[string]$adapter.Name
        driver=[string]$adapter.Driver
        aberturasSeguidas=$chain
        melhorSequencia=$maximum
        maiorSemModsSegundos=$clean
        maiorComModsSegundos=$mods
        falhas=$failures
        naoConfirmadas=$other
        sessoes=$matchesList
    }
}
if($Base){
    $ErrorActionPreference='Stop'
    Get-StabilityReport $Base $Gpu
}
