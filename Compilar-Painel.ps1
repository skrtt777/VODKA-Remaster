param([switch]$Teste)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try{
    & "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /warnaserror+ /target:winexe /r:System.Web.Extensions.dll /win32icon:logo.ico /out:Painel.exe Painel.cs
    if($LASTEXITCODE){throw 'Falha ao compilar F4.'}
    if($Teste){
        $tmp=Join-Path ([IO.Path]::GetTempPath()) ('DV-F4-'+[guid]::NewGuid().ToString('N'))
        try{
            foreach($variant in 'series-s','series-x','tema-rgb'){
                $profile=if($variant -eq 'tema-rgb'){'series-x'}else{$variant}
                $dir="$tmp\$variant"
                [void][IO.Directory]::CreateDirectory($dir)
                Copy-Item 'Padrao\settings.ini','Padrao\bindings.ini','logo.png','opcoes.json','Painel.exe' $dir
                $index=if($profile -eq 'series-s'){2}else{10}
                [IO.File]::WriteAllText("$dir\preferencias.json",(@{Resolution=$index;ConsoleModel=$profile}|ConvertTo-Json))
                $proc=New-Object Diagnostics.ProcessStartInfo
                $proc.FileName="$dir\Painel.exe";$proc.WorkingDirectory=$dir;$proc.Arguments='test "'+$dir+'"'
                $proc.UseShellExecute=$false;$proc.CreateNoWindow=$true;$proc.WindowStyle='Hidden'
                if($profile -eq 'series-x'){
                    $proc.EnvironmentVariables['REMASTER_HUD_THEME']=if($variant -eq 'tema-rgb'){'#FF3190'}else{'cyan'}
                    $proc.EnvironmentVariables['REMASTER_DIAGNOSTICS']='1'
                }
                $run=[Diagnostics.Process]::Start($proc)
                if(!$run.WaitForExit(60000)){throw 'F4 não concluiu os testes.'}
                if($run.ExitCode -ne 0){Get-Content "$dir\painel.log" -Tail 5;throw 'Falha no F4.'}
                "F4 $variant OK"
            }
        }finally{
            if([IO.Directory]::Exists($tmp) -and [IO.Path]::GetFileName($tmp) -match '^DV-F4-[0-9a-f]{32}$'){Remove-Item -LiteralPath $tmp -Recurse -Force}
        }
    }
}finally{Pop-Location}
