# Na raiz do projeto. Empacota os PNGs de corpo inteiro e só publica o recurso completo.
param([string]$Regerar = "")
$ErrorActionPreference='Stop'
$exe=Join-Path $env:TEMP "ik-folhas.exe"
& "$env:WINDIR/Microsoft.NET/Framework64/v4.0.30319/csc.exe" /nologo /optimize+ "/out:$exe" /r:System.Drawing.dll ferramentas\animacao\Folhas.cs
if ($LASTEXITCODE -ne 0) { throw "Falha de compilação" }
& $exe $Regerar
if ($LASTEXITCODE -ne 0) { throw "Falha ao montar as folhas" }
