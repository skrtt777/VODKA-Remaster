param([switch]$Inicializar,[string]$Pacote)
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$keyName='DimasVodka.Update.1'
if($Inicializar){
    if((Test-Path 'assinatura.pub') -or [Security.Cryptography.CngKey]::Exists($keyName)){throw 'A chave já existe.'}
    $cfg=[Security.Cryptography.CngKeyCreationParameters]::new()
    $cfg.KeyUsage=[Security.Cryptography.CngKeyUsages]::Signing
    $cfg.ExportPolicy=[Security.Cryptography.CngExportPolicies]::None
    $cfg.Parameters.Add([Security.Cryptography.CngProperty]::new('Length',[BitConverter]::GetBytes(3072),[Security.Cryptography.CngPropertyOptions]::None))
    $key=[Security.Cryptography.CngKey]::Create([Security.Cryptography.CngAlgorithm]::Rsa,$keyName,$cfg)
    try{[Convert]::ToBase64String($key.Export([Security.Cryptography.CngKeyBlobFormat]::GenericPublicBlob)) | Set-Content assinatura.pub -Encoding ASCII}finally{$key.Dispose()}
    return
}
if(!$Pacote){throw 'Informe o ZIP usado na compilação com -Pacote.'}
$body=python indexar.py $Pacote
if($LASTEXITCODE -or !$body){throw 'Falha ao indexar versão'}
$key=[Security.Cryptography.CngKey]::Open($keyName)
try{
    $public=[Convert]::ToBase64String($key.Export([Security.Cryptography.CngKeyBlobFormat]::GenericPublicBlob))
    if($public -cne (Get-Content assinatura.pub -Raw).Trim()){throw 'A chave não corresponde ao aplicativo.'}
    $rsa=[Security.Cryptography.RSACng]::new($key)
    $data=[Text.Encoding]::UTF8.GetBytes($body)
    $sig=$rsa.SignData($data,[Security.Cryptography.HashAlgorithmName]::SHA256,[Security.Cryptography.RSASignaturePadding]::Pkcs1)
    @{data=[Convert]::ToBase64String($data);signature=[Convert]::ToBase64String($sig)}|ConvertTo-Json -Compress|Set-Content atualizacao.json -Encoding ASCII
}finally{if($rsa){$rsa.Dispose()};$key.Dispose()}
