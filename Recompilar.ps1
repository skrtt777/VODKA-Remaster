param([switch]$Novo)
$ErrorActionPreference="Stop"
# -Novo compila o Motor novo (fontes em motor-novo); sem ele, o Motor padrão (fontes em upstream).
Push-Location "$PSScriptRoot\$(if($Novo){'motor-novo'}else{'upstream'})"
try{
    $env:Path="$env:USERPROFILE\.cargo\bin;$env:Path"
    $env:RUSTFLAGS="--remap-path-prefix=$env:USERPROFILE=Remaster"
    $env:RUST_MIN_STACK="33554432"
    $env:VODKA_BUILD_ID='dimas-'+[guid]::NewGuid().ToString('N')
    [void][IO.Directory]::CreateDirectory("$PSScriptRoot\motores")
    cargo rustc --bin vodka -j 6 --locked --release -p larp --target x86_64-pc-windows-msvc -- -C lto=thin -C codegen-units=8
    if($LASTEXITCODE -ne 0){throw "Falha de compilação"}
    $built="target\x86_64-pc-windows-msvc\release\vodka.exe"
    $manifest=& $built shader-key
    if($LASTEXITCODE -ne 0 -or "$manifest" -notmatch $(if($Novo){"14772a471806fe9d"}else{"f7ddeb45223fe888"})){throw "Verifique o manifesto de shaders"}
    Copy-Item $built "$PSScriptRoot\motores\$(if($Novo){'novo.exe'}else{'remaster.exe'})" -Force
    # O motor novo usa os shaders substitutos da própria compilação.
    if($Novo){[void][IO.Directory]::CreateDirectory("$PSScriptRoot\motores\shaders-novo");Copy-Item "target\shader-replace\*" "$PSScriptRoot\motores\shaders-novo" -Recurse -Force}
}finally{Pop-Location}


