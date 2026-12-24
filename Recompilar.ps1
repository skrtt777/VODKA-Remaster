$ErrorActionPreference="Stop"
Push-Location "$PSScriptRoot\upstream"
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
    if($LASTEXITCODE -ne 0 -or "$manifest" -notmatch "f7ddeb45223fe888"){throw "Verifique o manifesto de shaders"}
    $name=if(Test-Path "crates\larp-gpu\src\heapfeed\free.rs"){"novo.exe"}else{"remaster.exe"}
    Copy-Item $built "$PSScriptRoot\motores\$name" -Force
}finally{Pop-Location}


