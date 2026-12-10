param([switch]$FetchEngineSource, [string]$EngineArchive, [string]$GameArchive)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path -Parent $PSScriptRoot
$lock = Get-Content -Raw (Join-Path $root 'upstream.json') | ConvertFrom-Json
$cache = Join-Path $root '.upstream'
$dist = Join-Path $root 'dist/windows'
$stage = Join-Path $root 'dist/windows-stage'
New-Item -ItemType Directory -Force $cache, (Join-Path $root 'dist') | Out-Null
if (!(Get-Command python -ErrorAction SilentlyContinue)) { throw 'Instale Python 3 antes de executar.' }
if (!(Get-Command git -ErrorAction SilentlyContinue)) { throw 'Instale Git antes de executar.' }
if (Test-Path $dist) { throw 'dist/windows ja existe. Preserve os mundos e renomeie a pasta antes de preparar outro pacote.' }
if (Test-Path $stage) { throw 'dist/windows-stage ja existe. Revise a preparacao anterior e remova apenas a pasta de staging se necessario.' }

function Invoke-GitChecked {
    param([string[]]$GitArgs)
    & git @GitArgs
    if ($LASTEXITCODE -ne 0) { throw ('Git falhou: ' + ($GitArgs -join ' ')) }
}

$game = Join-Path $cache ('voxelibre-' + $lock.voxelibre.version)
$gameCommit = $null
if ($GameArchive) {
    $gameArchivePath = (Resolve-Path $GameArchive).Path
    $extracted = Join-Path $cache ('game-archive-' + [Guid]::NewGuid().ToString('N'))
    Expand-Archive -Path $gameArchivePath -DestinationPath $extracted
    $candidates = @(Get-ChildItem $extracted -Filter 'game.conf' -Recurse -File)
    if ($candidates.Count -ne 1) { throw 'Arquivo do VoxeLibre invalido.' }
    $game = $candidates[0].Directory.FullName
    if (!(Select-String -Path $candidates[0].FullName -Pattern '^version\s*=\s*0\.92\.4\s*$' -Quiet)) { throw 'O arquivo precisa ser da versao 0.92.4.' }
    $gameCommit = 'archive-sha256:' + (Get-FileHash $gameArchivePath -Algorithm SHA256).Hash
} elseif (!(Test-Path $game)) {
    $tag = $null
    foreach ($candidate in $lock.voxelibre.tag_candidates) {
        $ref = & git ls-remote --exit-code --tags $lock.voxelibre.repository ('refs/tags/' + $candidate)
        if ($LASTEXITCODE -eq 0 -and $ref) { $tag = $candidate; break }
        if ($LASTEXITCODE -ne 2) { throw 'Nao foi possivel consultar as tags oficiais do VoxeLibre.' }
    }
    if (!$tag) { throw 'Tag oficial do VoxeLibre 0.92.4 nao localizada. Nenhuma versao alternativa sera baixada automaticamente.' }
    Invoke-GitChecked -GitArgs @('clone','--depth','1','--branch',$tag,$lock.voxelibre.repository,$game)
}
if (!$GameArchive) {
$gameCommit = (& git -C $game rev-parse HEAD)
if ($LASTEXITCODE -ne 0) { throw 'Cache do VoxeLibre invalido.' }
$gameTags = @(& git -C $game tag --points-at HEAD)
if ($LASTEXITCODE -ne 0 -or !($gameTags | Where-Object { $_ -in $lock.voxelibre.tag_candidates })) { throw 'Cache nao corresponde a versao solicitada.' }
if (@(& git -C $game status --porcelain).Count -ne 0) { throw 'Cache do jogo modificado; use uma copia limpa.' }
}
if (!(Test-Path (Join-Path $game 'game.conf'))) { throw 'game.conf ausente no VoxeLibre.' }
if ($FetchEngineSource) {
    $engine = Join-Path $cache ('luanti-' + $lock.luanti.version)
    if (!(Test-Path $engine)) {
        Invoke-GitChecked -GitArgs @('clone','--depth','1','--branch',$lock.luanti.version,'--recurse-submodules',$lock.luanti.repository,$engine)
    }
    $engineCommit = & git -C $engine rev-parse HEAD
    if ($LASTEXITCODE -ne 0 -or $engineCommit -ne $lock.luanti.commit) { throw 'Revisao inesperada do Luanti.' }
}

$zip = if ($EngineArchive) { (Resolve-Path $EngineArchive).Path } else { Join-Path $cache ('luanti-' + $lock.luanti.version + '-win64.zip') }
if (!(Test-Path $zip)) {
    Invoke-WebRequest -UseBasicParsing -Uri $lock.luanti.windows_x64 -OutFile ($zip + '.partial')
    Move-Item ($zip + '.partial') $zip
}
New-Item -ItemType Directory -Path $stage | Out-Null
Expand-Archive -Path $zip -DestinationPath $stage
$exe = @(Get-ChildItem -Path $stage -Recurse -File | Where-Object { $_.Name -in @('luanti.exe','minetest.exe') })
if ($exe.Count -ne 1) { throw 'Executavel do Luanti nao encontrado de forma inequivoca.' }
$runtime = Split-Path -Parent $exe[0].Directory.FullName
if (!(Test-Path (Join-Path $runtime 'builtin/mainmenu/init.lua'))) { $runtime = $exe[0].Directory.FullName }
$init = Join-Path $runtime 'builtin/mainmenu/init.lua'
if (!(Test-Path $init)) { throw 'Menu nativo ausente no pacote.' }
$utf8 = New-Object System.Text.UTF8Encoding($false)
& python (Join-Path $root 'scripts/patch-client.py') --runtime $runtime
if ($LASTEXITCODE -ne 0) { throw 'Falha ao aplicar o menu inicial.' }
$games = Join-Path $runtime 'games'
New-Item -ItemType Directory -Force $games | Out-Null
$target = Join-Path $games 'voxelibre'
if (Test-Path $target) { throw 'O pacote ja contem voxelibre.' }
New-Item -ItemType Directory -Path $target | Out-Null
Get-ChildItem -Force $game | Where-Object { $_.Name -ne '.git' } | Copy-Item -Destination $target -Recurse
& python (Join-Path $root 'scripts/patch-client.py') --game $target
if ($LASTEXITCODE -ne 0) { throw 'Falha ao aplicar as regras do jogo.' }
$config = Join-Path $runtime 'minetest.conf'
if (!(Test-Path $config)) { [IO.File]::WriteAllText($config, "language = pt_BR`n", $utf8) }
$relativeExe = $exe[0].FullName.Substring($runtime.Length).TrimStart('\')
$bat = "@echo off`r`ncd /d `"%~dp0`"`r`n`"%~dp0$relativeExe`"`r`n"
[IO.File]::WriteAllText((Join-Path $runtime 'JOGAR.bat'),$bat,[Text.Encoding]::ASCII)
$manifest = [ordered]@{luanti_version=$lock.luanti.version;luanti_commit=$lock.luanti.commit;voxelibre_version=$lock.voxelibre.version;voxelibre_commit=$gameCommit;windows_archive_sha256=(Get-FileHash $zip -Algorithm SHA256).Hash;engine_source=$lock.luanti.repository;game_source=$lock.voxelibre.repository;pause_menu_custom=[bool]$EngineArchive;modifications='Native menus, fixed skins and project world generation'}
[IO.File]::WriteAllText((Join-Path $runtime 'SOURCE-MANIFEST.json'),($manifest | ConvertTo-Json),$utf8)
Copy-Item (Join-Path $root 'README.md') (Join-Path $runtime 'PROJECT-README.md')
if ($runtime -eq $stage) { Move-Item $stage $dist } else { Move-Item $runtime $dist; Remove-Item $stage -Recurse -Force }
Write-Host "Pacote preparado: $dist"
Write-Host 'Execute JOGAR.bat. A execucao grafica deve ser validada no Windows.'
 -Quiet)) { throw 'O arquivo precisa ser da versao 0.92.4.' }
    $gameCommit = 'archive-sha256:' + (Get-FileHash $gameArchivePath -Algorithm SHA256).Hash
} elseif (!(Test-Path $game)) {
    $tag = $null
    foreach ($candidate in $lock.voxelibre.tag_candidates) {
        $ref = & git ls-remote --exit-code --tags $lock.voxelibre.repository ('refs/tags/' + $candidate)
        if ($LASTEXITCODE -eq 0 -and $ref) { $tag = $candidate; break }
        if ($LASTEXITCODE -ne 2) { throw 'Nao foi possivel consultar as tags oficiais do VoxeLibre.' }
    }
    if (!$tag) { throw 'Tag oficial do VoxeLibre 0.92.4 nao localizada. Nenhuma versao alternativa sera baixada automaticamente.' }
    Invoke-GitChecked -GitArgs @('clone','--depth','1','--branch',$tag,$lock.voxelibre.repository,$game)
}
$gameCommit = (& git -C $game rev-parse HEAD)
if ($LASTEXITCODE -ne 0) { throw 'Cache do VoxeLibre invalido.' }
$gameTags = @(& git -C $game tag --points-at HEAD)
if ($LASTEXITCODE -ne 0 -or !($gameTags | Where-Object { $_ -in $lock.voxelibre.tag_candidates })) { throw 'Cache nao corresponde a versao solicitada.' }
if (@(& git -C $game status --porcelain).Count -ne 0) { throw 'Cache do jogo modificado; use uma copia limpa.' }
if (!(Test-Path (Join-Path $game 'game.conf'))) { throw 'game.conf ausente no VoxeLibre.' }
if ($FetchEngineSource) {
    $engine = Join-Path $cache ('luanti-' + $lock.luanti.version)
    if (!(Test-Path $engine)) {
        Invoke-GitChecked -GitArgs @('clone','--depth','1','--branch',$lock.luanti.version,'--recurse-submodules',$lock.luanti.repository,$engine)
    }
    $engineCommit = & git -C $engine rev-parse HEAD
    if ($LASTEXITCODE -ne 0 -or $engineCommit -ne $lock.luanti.commit) { throw 'Revisao inesperada do Luanti.' }
}

$zip = if ($EngineArchive) { (Resolve-Path $EngineArchive).Path } else { Join-Path $cache ('luanti-' + $lock.luanti.version + '-win64.zip') }
if (!(Test-Path $zip)) {
    Invoke-WebRequest -UseBasicParsing -Uri $lock.luanti.windows_x64 -OutFile ($zip + '.partial')
    Move-Item ($zip + '.partial') $zip
}
New-Item -ItemType Directory -Path $stage | Out-Null
Expand-Archive -Path $zip -DestinationPath $stage
$exe = @(Get-ChildItem -Path $stage -Recurse -File | Where-Object { $_.Name -in @('luanti.exe','minetest.exe') })
if ($exe.Count -ne 1) { throw 'Executavel do Luanti nao encontrado de forma inequivoca.' }
$runtime = Split-Path -Parent $exe[0].Directory.FullName
if (!(Test-Path (Join-Path $runtime 'builtin/mainmenu/init.lua'))) { $runtime = $exe[0].Directory.FullName }
$init = Join-Path $runtime 'builtin/mainmenu/init.lua'
if (!(Test-Path $init)) { throw 'Menu nativo ausente no pacote.' }
$utf8 = New-Object System.Text.UTF8Encoding($false)
& python (Join-Path $root 'scripts/patch-client.py') --runtime $runtime
if ($LASTEXITCODE -ne 0) { throw 'Falha ao aplicar o menu inicial.' }
$games = Join-Path $runtime 'games'
New-Item -ItemType Directory -Force $games | Out-Null
$target = Join-Path $games 'voxelibre'
if (Test-Path $target) { throw 'O pacote ja contem voxelibre.' }
New-Item -ItemType Directory -Path $target | Out-Null
Get-ChildItem -Force $game | Where-Object { $_.Name -ne '.git' } | Copy-Item -Destination $target -Recurse
& python (Join-Path $root 'scripts/patch-client.py') --game $target
if ($LASTEXITCODE -ne 0) { throw 'Falha ao desativar skins.' }
$config = Join-Path $runtime 'minetest.conf'
if (!(Test-Path $config)) { [IO.File]::WriteAllText($config, "language = pt_BR`n", $utf8) }
$relativeExe = $exe[0].FullName.Substring($runtime.Length).TrimStart('\')
$bat = "@echo off`r`ncd /d `"%~dp0`"`r`n`"%~dp0$relativeExe`"`r`n"
[IO.File]::WriteAllText((Join-Path $runtime 'JOGAR.bat'),$bat,[Text.Encoding]::ASCII)
$manifest = [ordered]@{luanti_version=$lock.luanti.version;luanti_commit=$lock.luanti.commit;voxelibre_version=$lock.voxelibre.version;voxelibre_commit=$gameCommit;windows_archive_sha256=(Get-FileHash $zip -Algorithm SHA256).Hash;engine_source=$lock.luanti.repository;game_source=$lock.voxelibre.repository;pause_menu_custom=[bool]$EngineArchive;modifications='Native menu and fixed skin policy from this repository'}
[IO.File]::WriteAllText((Join-Path $runtime 'SOURCE-MANIFEST.json'),($manifest | ConvertTo-Json),$utf8)
Copy-Item (Join-Path $root 'README.md') (Join-Path $runtime 'PROJECT-README.md')
if ($runtime -eq $stage) { Move-Item $stage $dist } else { Move-Item $runtime $dist; Remove-Item $stage -Recurse -Force }
Write-Host "Pacote preparado: $dist"
Write-Host 'Execute JOGAR.bat. A execucao grafica deve ser validada no Windows.'
