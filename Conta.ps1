# Conta do GitHub dos testadores. Usa um GitHub App que só lê este repositório: nenhuma senha passa pelo painel
# e não há segredo aqui. O acesso fica cifrado pelo Windows, só para este usuário deste PC, em conta.dat.
$ghRepo='skrtt777/VODKA-Remaster'
# Client ID público do aplicativo. Vazio = entrada desligada, e o painel se comporta como antes.
$ghClient=''
$ghDevicePage='https://github.com/login/device'
$ghAgain='Entre no GitHub de novo: o acesso venceu ou foi retirado.'
function Test-GhReady{return $ghClient -cmatch '^Iv[0-9A-Za-z.]{14,30}$'}
function Get-GhFile([string]$base){return Get-LocalPath $base 'conta.dat'}
function Read-GhAccount([string]$base){
    $file=Get-GhFile $base
    if(![IO.File]::Exists($file) -or [IO.FileInfo]::new($file).Length -gt 16KB){return}
    # Um arquivo de outro PC ou danificado vale como nenhuma conta.
    try{
        Add-Type -AssemblyName System.Security
        $plain=[Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String([IO.File]::ReadAllText($file)),$null,'CurrentUser')
        $doc=[Text.Encoding]::UTF8.GetString($plain)|ConvertFrom-Json
        if($doc.access -and $doc.client -ceq $ghClient){return $doc}
    }catch{}
}
function Save-GhAccount([string]$base,$answer,[string]$login){
    Add-Type -AssemblyName System.Security
    $doc=@{client=$ghClient;login=$login;access=$answer.access_token;refresh="$($answer.refresh_token)";until=0}
    if($answer.expires_in){$doc.until=[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()+[long]$answer.expires_in}
    $bytes=[Text.Encoding]::UTF8.GetBytes(($doc|ConvertTo-Json -Compress))
    Write-LocalText (Get-GhFile $base) ([Convert]::ToBase64String([Security.Cryptography.ProtectedData]::Protect($bytes,$null,'CurrentUser')))
}
function Remove-GhAccount([string]$base){[IO.File]::Delete((Get-GhFile $base))}
function Read-GhStream($response,[long]$limit){
    if($response.ContentLength -gt $limit){throw 'Resposta maior que a esperada.'}
    $source=$response.GetResponseStream()
    $data=[IO.MemoryStream]::new()
    try{
        $chunk=[byte[]]::new(65536)
        while(($n=$source.Read($chunk,0,$chunk.Length)) -gt 0){
            if($data.Length+$n -gt $limit){throw 'Resposta maior que a esperada.'}
            $data.Write($chunk,0,$n)
        }
        return ,$data.ToArray()
    }finally{$data.Dispose();$source.Dispose()}
}
# Somente os dois endereços de entrada do GitHub.
function Send-GhForm([ValidateSet('device/code','oauth/access_token')][string]$path,[hashtable]$fields){
    [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
    $body=[Text.Encoding]::ASCII.GetBytes((($fields.Keys|ForEach-Object {"$_="+[Uri]::EscapeDataString("$($fields[$_])")}) -join '&'))
    $request=[Net.HttpWebRequest]::Create("https://github.com/login/$path")
    $request.Method='POST';$request.Accept='application/json';$request.UserAgent='DimasVodka-Conta/1'
    $request.ContentType='application/x-www-form-urlencoded'
    $request.Timeout=15000;$request.ReadWriteTimeout=15000;$request.AllowAutoRedirect=$false
    $out=$request.GetRequestStream()
    try{$out.Write($body,0,$body.Length)}finally{$out.Dispose()}
    $response=$request.GetResponse()
    try{return [Text.Encoding]::UTF8.GetString((Read-GhStream $response 64KB))|ConvertFrom-Json}finally{$response.Dispose()}
}
# Lê api.github.com. O acesso nunca segue um redirecionamento: devolve o endereço para quem pediu.
function Read-GhApi([string]$token,[string]$path,[string]$accept,[long]$limit){
    [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
    $request=[Net.HttpWebRequest]::Create("https://api.github.com/$path")
    $request.Accept=$accept;$request.UserAgent='DimasVodka-Conta/1'
    $request.Headers['Authorization']="Bearer $token"
    $request.Headers['X-GitHub-Api-Version']='2022-11-28'
    $request.CachePolicy=[Net.Cache.RequestCachePolicy]::new([Net.Cache.RequestCacheLevel]::NoCacheNoStore)
    $request.Timeout=15000;$request.ReadWriteTimeout=30000;$request.AllowAutoRedirect=$false
    try{$response=$request.GetResponse()}catch{
        $web=$_.Exception.GetBaseException() -as [Net.WebException]
        $code=if($web -and $web.Response){[int]$web.Response.StatusCode}else{0}
        if($web -and $web.Response){$web.Response.Dispose()}
        if($code -eq 401){throw $ghAgain}
        if($code -eq 404){throw 'Sua conta do GitHub ainda não tem acesso. Aceite o convite do projeto e tente de novo.'}
        if($code -in 403,429){throw 'O GitHub recusou a consulta agora. Tente de novo em alguns minutos.'}
        throw 'Sem resposta do GitHub. Confira a internet e tente de novo.'
    }
    try{
        $status=[int]$response.StatusCode
        if($status -eq 200){return @{bytes=(Read-GhStream $response $limit);link=''}}
        if($status -eq 302){return @{bytes=$null;link="$($response.Headers['Location'])"}}
        throw 'Resposta inesperada do GitHub.'
    }finally{$response.Dispose()}
}
function Read-GhContent([string]$token,[string]$path,[long]$limit=1MB){
    $r=Read-GhApi $token "repos/$ghRepo/contents/$($path)?ref=beta" 'application/vnd.github.raw+json' $limit
    if(!$r.bytes){throw 'Resposta inesperada do GitHub.'}
    return ,$r.bytes
}
# O endereço assinado do arquivo dura alguns minutos e é lido sem o acesso da conta.
function Get-GhAssetLink([string]$token,[string]$tag,[string]$name){
    $r=Read-GhApi $token "repos/$ghRepo/releases/tags/$tag" 'application/vnd.github+json' 4MB
    $asset=@(([Text.Encoding]::UTF8.GetString($r.bytes)|ConvertFrom-Json).assets|Where-Object name -ceq $name)
    if($asset.Count -ne 1 -or "$($asset[0].id)" -notmatch '^\d+$'){throw 'A versão ainda não tem o arquivo para baixar.'}
    $link=(Read-GhApi $token "repos/$ghRepo/releases/assets/$($asset[0].id)" 'application/octet-stream' 1KB).link
    $uri=$link -as [Uri]
    if(!$uri -or !$uri.IsAbsoluteUri -or $uri.Scheme -ne 'https' -or $uri.Host -notin 'release-assets.githubusercontent.com','objects.githubusercontent.com'){throw 'Origem inesperada no download.'}
    return $link
}
# Acesso válido, renovado quando falta pouco. Vazio sem conta. A renovação só vale uma vez, por isso a trava.
function Get-GhToken([string]$base){
    if(!(Test-GhReady)){return ''}
    $now=[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $doc=Read-GhAccount $base
    if(!$doc){return ''}
    if(!$doc.until -or $doc.until -gt $now+300){return $doc.access}
    $lock=$null
    for($i=0;!$lock;$i++){
        try{$lock=[IO.File]::Open((Get-LocalPath $base '.dimas-conta.lock'),'OpenOrCreate','ReadWrite','None')}
        catch{if($i -ge 100){throw 'Outra janela está renovando o acesso. Tente de novo.'};Start-Sleep -Milliseconds 200}
    }
    try{
        $doc=Read-GhAccount $base
        if(!$doc){return ''}
        if($doc.until -gt $now+300){return $doc.access}
        if(!$doc.refresh){Remove-GhAccount $base;throw $ghAgain}
        $answer=Send-GhForm 'oauth/access_token' @{client_id=$ghClient;grant_type='refresh_token';refresh_token=$doc.refresh}
        if(!$answer.access_token){
            if($answer.error -eq 'bad_refresh_token'){Remove-GhAccount $base;throw $ghAgain}
            throw 'O GitHub não renovou o acesso. Tente de novo.'
        }
        Save-GhAccount $base $answer $doc.login
        return $answer.access_token
    }finally{$lock.Dispose()}
}
# Entrada com código. Roda fora da janela; $s leva o código e o resultado, e $s.cancel interrompe.
function Connect-GhAccount([string]$base,$s){
    if(!(Test-GhReady)){throw 'A entrada pelo GitHub ainda não foi configurada nesta versão.'}
    $start=Send-GhForm 'device/code' @{client_id=$ghClient}
    if($start.user_code -cnotmatch '^[A-Z0-9]{4}-[A-Z0-9]{4}$' -or !$start.device_code){throw 'O GitHub não entregou um código. Tente de novo.'}
    $wait=[math]::Max(5,[int]$start.interval)
    $end=[DateTime]::UtcNow.AddSeconds([math]::Min(900,[int]$start.expires_in))
    $s.code=$start.user_code
    while($true){
        $next=[DateTime]::UtcNow.AddSeconds($wait)
        while([DateTime]::UtcNow -lt $next){if($s.cancel){return};Start-Sleep -Milliseconds 200}
        if([DateTime]::UtcNow -gt $end){throw 'O código venceu. Clique em Entrar para gerar outro.'}
        # Uma falha de rede no meio da espera não perde o código.
        try{$answer=Send-GhForm 'oauth/access_token' @{client_id=$ghClient;device_code=$start.device_code;grant_type='urn:ietf:params:oauth:grant-type:device_code'}}catch{continue}
        if($s.cancel){return}
        if($answer.access_token){break}
        switch("$($answer.error)"){
            'authorization_pending'{}
            'slow_down'{$wait=[math]::Max($wait+5,[int]$answer.interval)}
            'expired_token'{throw 'O código venceu. Clique em Entrar para gerar outro.'}
            'access_denied'{throw 'A entrada foi cancelada no GitHub.'}
            default{throw 'O GitHub recusou a entrada. Tente de novo.'}
        }
    }
    $user=[Text.Encoding]::UTF8.GetString((Read-GhApi $answer.access_token 'user' 'application/vnd.github+json' 256KB).bytes)|ConvertFrom-Json
    if($user.login -notmatch '^[A-Za-z0-9-]{1,39}(_[A-Za-z0-9]+)?$'){throw 'Resposta inesperada do GitHub.'}
    Save-GhAccount $base $answer $user.login
    $s.login=$user.login
    # A conta fica guardada mesmo sem convite aceito: depois de aceitar, basta verificar de novo.
    try{[void](Read-GhContent $answer.access_token 'atualizacao.json');$s.access=$true}catch{$s.note=$_.Exception.Message}
}
