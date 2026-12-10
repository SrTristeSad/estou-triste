param([string]$Destination = '.upstream/voxelibre-0.92.4.zip', [string]$LocalArchive)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
# SHA256 of the original 0.92.4 archive used in the standalone Base3D build.
$expected = '6215d4da27900874959ff586fb266091be3d4161b9d4f5d27ce0d0cdc49f1af2'
$destination = [IO.Path]::GetFullPath($Destination)
$parent = Split-Path -Parent $destination
New-Item -ItemType Directory -Force -Path $parent | Out-Null
function Test-Archive([string]$Path) {
    return (Test-Path -LiteralPath $Path -PathType Leaf) -and ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ieq $expected)
}
if (Test-Archive $destination) { Write-Host 'Arquivo 0.92.4 verificado no cache.'; return }
if ($LocalArchive) {
    if (!(Test-Archive $LocalArchive)) { throw 'O arquivo local nao corresponde ao SHA256 fixado.' }
    Copy-Item -LiteralPath $LocalArchive -Destination $destination -Force
    return
}
$urls = @(
    'https://content.luanti.org/uploads/3e11bd7181.zip',
    'https://contentdb.milcho.org/storage/releases/6/39534.zip'
)
foreach ($url in $urls) {
    $tmp = $destination + '.partial-' + [Guid]::NewGuid().ToString('N')
    try {
        Write-Host "Tentando obter arquivo fixado: $url"
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp -TimeoutSec 120
        if (!(Test-Archive $tmp)) { throw 'SHA256 divergente; arquivo rejeitado.' }
        Move-Item -LiteralPath $tmp -Destination $destination -Force
        Write-Host 'VoxeLibre 0.92.4: SHA256 conferido.'
        return
    } catch { Write-Warning $_.Exception.Message }
    finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
}
throw 'Nenhuma origem forneceu o arquivo exato. Use -LocalArchive com o ZIP original; nenhuma outra versao sera instalada.'
