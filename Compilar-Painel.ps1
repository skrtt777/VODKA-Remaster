param([switch]$Teste)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try{
    & "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /warnaserror+ /target:winexe /win32icon:logo.ico /out:Painel.exe Painel.cs
    if($LASTEXITCODE){throw 'Falha ao compilar F4.'}
    if(!$Teste){return}
    $temp=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
    $work=Join-Path $temp ('DV-F4-'+[guid]::NewGuid().ToString('N'))
    try{
        foreach($variant in 'series-s','series-x'){
            $dir=Join-Path $work $variant
            [void][IO.Directory]::CreateDirectory($dir)
            Copy-Item 'Padrao\settings.ini','Padrao\bindings.ini','logo.png','Painel.exe' $dir
            [IO.File]::WriteAllText("$dir\preferencias.json",(@{Resolution=2;ConsoleModel=$variant}|ConvertTo-Json))
            $ps=[Diagnostics.ProcessStartInfo]::new()
            $ps.FileName="$dir\Painel.exe"
            $ps.WorkingDirectory=$dir
            $ps.Arguments='test "'+$dir+'"'
            $ps.UseShellExecute=$false
            $ps.CreateNoWindow=$true
            $ps.WindowStyle='Hidden'
            $test=[Diagnostics.Process]::Start($ps)
            if(!$test.WaitForExit(60000)){throw 'F4 não concluiu os testes.'}
            if($test.ExitCode -ne 0){Get-Content "$dir\painel.log" -Tail 5 -Encoding UTF8;throw "Falha no F4 $variant."}
            "F4 $variant OK"
        }
    }finally{
        if([IO.Directory]::Exists($work) -and [IO.Path]::GetDirectoryName($work) -eq $temp.TrimEnd('\') -and
            [IO.Path]::GetFileName($work) -match '^DV-F4-[0-9a-f]{32}$' -and
            !([IO.File]::GetAttributes($work) -band [IO.FileAttributes]::ReparsePoint)){
            Remove-Item -LiteralPath $work -Recurse -Force
        }
    }
}finally{Pop-Location}
