<#
  호야 계정 바꾸기 — 이미 깔린 도구의 로그인 계정만 바꾼다. 프로그램을 설치하지 않는다.
  (컴퓨터 이름이 한글이면 Vercel 이 멈추므로, 물어보고 작은 보정 파일만 만든다)
  대상: Claude Code · GitHub · Vercel · Supabase · Codex(ChatGPT) 중 이 PC 에 깔린 것

  옵션  -DryRun   지금 계정만 보여 주고 아무것도 바꾸지 않음

  로그인은 각 도구의 공식 명령(브라우저 승인)으로 한다. 비밀번호·토큰을 보거나 저장하지 않고, 기록 파일도 만들지 않는다.
  파일 인코딩: UTF-8 with BOM (윈도우 파워셸 5.1 한글 깨짐 방지)
#>
[CmdletBinding()]
param([switch]$DryRun)

$ErrorActionPreference = 'Continue'   # 로그인 도구들이 안내를 오류 줄로 찍어도 멈추지 않게
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
try { $Host.UI.RawUI.WindowTitle = '호야 계정 바꾸기' } catch {}

function Say([string]$t, [string]$c = 'White') { Write-Host $t -ForegroundColor $c }
function Say-Ok([string]$t)   { Say "    ✔ $t" 'Green' }
function Say-Warn([string]$t) { Say "    ! $t" 'Yellow' }
function Say-Fail([string]$t) { Say "    ✖ $t" 'Red' }
function Say-Info([string]$t) { Say "      $t" 'Gray' }
function Ask-YesNo([string]$Question, [bool]$Default) {
    $a = Read-Host "    $Question [$(if ($Default) { 'Y/n' } else { 'y/N' })]"
    if ([string]::IsNullOrWhiteSpace($a)) { return $Default }
    return ($a.Trim() -match '^(y|yes|ㅛ|예|네|응|ㅇ)$')
}
function Test-Cmd([string]$Name) { return [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

function Test-QuietExit([string]$Exe, [string[]]$Arguments) {
    # 입력을 비워 실행해 로그인 화면이 저절로 뜨지 않게 한다. 종료 코드 0 이면 참
    try { $null | & $Exe @Arguments *> $null; return ($LASTEXITCODE -eq 0) } catch { return $false }
}
function Start-InConsole([string]$Exe, [string[]]$ArgList) {
    # 입출력을 가로채지 않고 이 창 그대로 실행 (코드 붙여넣기·Enter 가 되게)
    $c = Get-Command $Exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $c) { throw "$Exe 를 찾지 못했습니다." }
    [void](Start-Process -FilePath $c.Source -ArgumentList $ArgList -NoNewWindow -Wait -PassThru)
}
function Invoke-OpenFirstUrl([scriptblock]$Cmd) {
    # 로그인 명령이 찍는 첫 https 주소를 브라우저로 대신 연다
    $esc = [char]27
    $script:UrlOpened = $false
    & $Cmd 2>&1 | ForEach-Object {
        $raw = if ($_ -is [System.Management.Automation.ErrorRecord]) { "$($_.TargetObject)" } else { "$_" }
        $line = ($raw -replace "$esc\[[0-9;?]*[A-Za-z]", '' -replace "$esc\]8;;[^$esc]*$esc\\", '')
        Write-Host $line
        if (-not $script:UrlOpened -and $line -match '(https://[^\s"''<>]+)') {
            $script:UrlOpened = $true
            try { Start-Process $Matches[1]; Say-Ok '브라우저를 열었습니다. 브라우저에서 승인하세요.' } catch { Say-Warn '브라우저를 못 열었습니다. 위 주소를 직접 여세요.' }
        }
    }
}

# ── 한글 컴퓨터 이름 보정 ──
#  Vercel CLI 는 컴퓨터 이름을 통신 머리말에 그대로 넣어서, 이름에 한글이 있으면 로그인·토큰 갱신이
#  "Cannot convert argument to a ByteString" 오류로 죽는다 (69.10.0 에서 재현, 2026-12-28).
#  컴퓨터 이름은 그대로 두고 vercel 을 실행할 때만 영문 이름(HOYA-PC)을 보여 주는 실행 파일을 PATH 맨 앞에 둔다.
$VercelShimDir = Join-Path $env:LOCALAPPDATA 'HoyaKit\shim'
function Test-NonAsciiHost {
    $n = "$env:COMPUTERNAME"
    try { $n += [Net.Dns]::GetHostName() } catch {}
    try { $n += (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -ErrorAction Stop).Hostname } catch {}
    return ($n -match '[^\x00-\x7F]')
}
function Get-RealVercelDir {
    # 보정 파일이 아닌 진짜 vercel.cmd 가 있는 폴더
    foreach ($c in @(Get-Command vercel.cmd -All -CommandType Application -ErrorAction SilentlyContinue)) {
        $d = Split-Path $c.Source
        if ($d.TrimEnd('\') -ne $VercelShimDir) { return $d.TrimEnd('\') }
    }
    return $null
}
function Test-VercelShimNeeded {
    if (-not (Test-NonAsciiHost) -or -not (Get-RealVercelDir)) { return $false }
    $first = Get-Command vercel.cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    return ((Split-Path $first.Source).TrimEnd('\') -ne $VercelShimDir)
}
function Install-VercelShim {
    $real = Get-RealVercelDir
    New-Item -ItemType Directory -Force $VercelShimDir | Out-Null
    # 사용자 폴더 이름이 한글이어도 깨지지 않게 %APPDATA% 로 적는다
    $cmdDir = $real; $shDir = "`$(cygpath -u '$real')"
    if ($real.StartsWith($env:APPDATA, [StringComparison]::OrdinalIgnoreCase)) {
        $rest = $real.Substring($env:APPDATA.Length)
        $cmdDir = "%APPDATA%$rest"; $shDir = "`$(cygpath -u `"`$APPDATA`")$($rest.Replace('\', '/'))"
    }
    $oem = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
    $utf8 = New-Object System.Text.UTF8Encoding $false
    # setlocal 을 쓰면 안 된다: npm 의 vercel.cmd 가 중간에 설정을 되돌려 보정이 풀린다
    foreach ($n in 'vercel', 'vc') {
        [IO.File]::WriteAllText((Join-Path $VercelShimDir "$n.cmd"), "@echo off`r`nset `"_CLUSTER_NETWORK_NAME_=HOYA-PC`"`r`n`"$cmdDir\$n.cmd`" %*`r`n", $oem)
        [IO.File]::WriteAllText((Join-Path $VercelShimDir $n), "#!/bin/sh`nexport _CLUSTER_NETWORK_NAME_=HOYA-PC`nexec `"$shDir/$n`" `"`$@`"`n", $utf8)   # Git Bash (Claude Code) 용
    }
    # 진짜 vercel 보다 먼저 찾게 사용자 PATH 맨 앞에 넣는다
    $u = @("$([Environment]::GetEnvironmentVariable('Path', 'User'))" -split ';' | Where-Object { $_ -and $_ -ne $VercelShimDir })
    [Environment]::SetEnvironmentVariable('Path', ((@($VercelShimDir) + $u) -join ';'), 'User')
    $env:Path = "$VercelShimDir;$env:Path"
    Say-Ok '컴퓨터 이름이 한글이라 Vercel 이 멈추는 문제를 보정했습니다. (컴퓨터 이름은 그대로)'
    Say-Info "되돌리기: $VercelShimDir 폴더를 지우면 됩니다."
    foreach ($p in ("$([Environment]::GetEnvironmentVariable('Path', 'Machine'))" -split ';')) {
        if ($p -and (Test-Path (Join-Path $p 'vercel.cmd') -ErrorAction SilentlyContinue)) { Say-Warn "vercel 이 시스템 폴더($p)에도 있어 새 창에서는 보정이 안 먹을 수 있습니다. 그러면 컴퓨터 이름을 영문으로 바꾸세요." }
    }
}

# Env: 이 환경 변수가 있으면 도구가 로그인 대신 그 열쇠를 써서 계정을 바꿔도 소용이 없다
$Tools = [ordered]@{
    claude   = @{ Name = 'Claude Code'; Exe = 'claude'; Site = 'claude.ai'; Env = @('ANTHROPIC_API_KEY', 'ANTHROPIC_AUTH_TOKEN', 'CLAUDE_CODE_OAUTH_TOKEN')
                  Hint = '브라우저가 저절로 열려요 → Claude 계정으로 승인. 코드가 나오면 이 창에 붙여 넣고 Enter.'
                  Test = { ($null | & claude auth status 2>$null | Out-String) -match '"loggedIn"\s*:\s*true' }
                  Account = { ($null | & claude auth status 2>$null | Out-String | ConvertFrom-Json).email }
                  Logout = { Test-QuietExit 'claude' @('auth', 'logout') }
                  Run = { Start-InConsole 'claude' @('auth', 'login') } }
    github   = @{ Name = 'GitHub'; Exe = 'gh'; Site = 'github.com'; Env = @('GH_TOKEN', 'GITHUB_TOKEN')
                  Hint = '브라우저가 저절로 열려요 → 코드는 이미 복사돼 있으니 붙여 넣고(Ctrl+V) 승인.'
                  Test = { Test-QuietExit 'gh' @('api', 'user', '--hostname', 'github.com') }   # auth status 는 안 쓰는 다른 계정이 만료돼도 실패로 나온다
                  Account = { $a = & gh api user --hostname github.com --jq .login 2>$null; if ($LASTEXITCODE -eq 0) { $a } }
                  Logout = { param($a) $x = @('auth', 'logout', '--hostname', 'github.com'); if ($a) { $x += @('--user', $a) }; if ((& gh auth logout --help 2>$null | Out-String) -match '--no-revoke') { $x += '--no-revoke' }; Test-QuietExit 'gh' $x }
                  Run = { Invoke-OpenFirstUrl { "`n" | & gh auth login --hostname github.com --git-protocol https --web --clipboard } } }
    vercel   = @{ Name = 'Vercel'; Exe = 'vercel.cmd'; Site = 'vercel.com'; Env = @('VERCEL_TOKEN')
                  Hint = '브라우저가 저절로 열려요 → Continue with GitHub 등으로 로그인 → 승인.'
                  Test = { Test-QuietExit 'vercel.cmd' @('whoami') }
                  Account = { $null | & vercel.cmd whoami 2>$null | Select-Object -Last 1 }
                  Logout = { Test-QuietExit 'vercel.cmd' @('logout') }
                  Run = { Invoke-OpenFirstUrl { $null | & vercel.cmd login } } }
    supabase = @{ Name = 'Supabase'; Exe = 'supabase'; Site = 'supabase.com'; Env = @('SUPABASE_ACCESS_TOKEN')
                  Hint = 'Enter 한 번 → 브라우저가 열리면 로그인 → 나온 확인 코드를 이 창에 붙여 넣고 Enter.'
                  Test = { Test-QuietExit 'supabase' @('projects', 'list') }
                  Logout = { Test-QuietExit 'supabase' @('logout', '--yes') }
                  Run = { Start-InConsole 'supabase' @('login') } }
    codex    = @{ Name = 'Codex (ChatGPT)'; Exe = 'codex'; Site = 'chatgpt.com'; Env = @()
                  Hint = '브라우저가 저절로 열려요 → ChatGPT 계정으로 로그인.'
                  Test = { Test-QuietExit 'codex' @('login', 'status') }
                  Logout = { Test-QuietExit 'codex' @('logout') }
                  Run = { Start-InConsole 'codex' @('login') } }
}

function Get-Account([hashtable]$t) {
    # 지금 계정 이름. 알려 주지 않는 도구(Supabase·Codex)는 빈 글자
    if (-not $t.Account) { return '' }
    try { return ("$(& $t.Account)").Trim() } catch { return '' }
}
function Update-GitIdentity {
    # git 이 새 GitHub 로그인을 쓰게 잇고, 커밋에 남는 이름은 묻고 바꾼다
    if (-not (Test-Cmd 'git')) { return }
    if (-not (Test-QuietExit 'gh' @('auth', 'setup-git', '--hostname', 'github.com'))) { Say-Warn 'git 과 GitHub 로그인을 잇지 못했습니다. 푸시가 안 되면 gh auth setup-git 을 실행하세요.' }
    $login = "$(& gh api user --hostname github.com --jq .login 2>$null)".Trim(); $id = "$(& gh api user --hostname github.com --jq .id 2>$null)".Trim()
    if ($login -notmatch '^[\w\-]+$' -or $id -notmatch '^\d+$') { return }
    $mail = "$id+$login@users.noreply.github.com"
    $n = "$(git config --global --get user.name)"; $m = "$(git config --global --get user.email)"
    if ($n -eq $login -and $m -eq $mail) { return }
    if ($n -or $m) {
        Say-Info "커밋에 남는 이름·이메일: $n <$m>"
        if (-not (Ask-YesNo '이것도 새 GitHub 계정으로 바꿀까요? (본인 것이 맞으면 n)' $false)) { return }
    }
    git config --global user.name $login; git config --global user.email $mail
    Say-Ok '커밋에 남는 이름·이메일의 기본값을 새 계정으로 바꿨습니다.'
    Say-Info '프로젝트 폴더에 따로 정해 둔 이름이 있으면 그 폴더에서는 그 이름이 그대로 쓰입니다.'
}
function Switch-Account([string]$Key, [bool]$SignedIn, [string]$Old) {
    $t = $Tools[$Key]
    Say ''
    Say "    [$($t.Name)]" 'Cyan'
    $set = @($t.Env | Where-Object { [Environment]::GetEnvironmentVariable($_) })
    if ($set) {
        Say-Fail "환경 변수 $($set -join ', ') 가 설정돼 있어 계정을 바꿔도 소용이 없습니다. 그 변수를 지운 뒤 다시 하세요. (바꾸지 않았습니다)"
        return
    }
    if ($Key -eq 'vercel' -and (Test-VercelShimNeeded)) {
        Say-Warn '컴퓨터 이름에 한글이 있어 Vercel 로그인이 오류로 멈춥니다.'
        if (Ask-YesNo '보정 파일을 만들까요? (컴퓨터 이름은 그대로. 안 만들면 나중에 배포할 때 또 멈출 수 있음)' $true) { Install-VercelShim }
        else { $env:_CLUSTER_NETWORK_NAME_ = 'HOYA-PC' }   # 이 창에서만
    }
    if ($SignedIn) {
        if (-not (& $t.Logout $Old)) { Say-Fail '로그아웃이 안 됐습니다. 계정을 바꾸지 않았습니다.'; return }
        Say-Ok '예전 계정을 로그아웃했습니다. 이제 새 계정으로 로그인하세요.'
    }
    $left = Get-Account $t   # GitHub 는 계정을 여러 개 담을 수 있어, 로그아웃해도 다른 계정이 남을 수 있다
    Say-Info $t.Hint
    try { & $t.Run } catch { Say-Fail $_.Exception.Message }
    if ($Key -eq 'codex' -and -not (& $t.Test)) {
        Say-Warn '브라우저 로그인이 안 됐습니다. 코드 입력 방식으로 다시 합니다 (화면의 주소·코드를 브라우저에 입력).'
        Invoke-OpenFirstUrl { $null | & codex login --device-auth }
    }
    if (-not (& $t.Test)) { Say-Fail '로그인이 확인되지 않습니다. 지금은 로그아웃된 상태이니 목록에서 다시 고르세요.'; return }
    $now = Get-Account $t
    if ($now -and $now -eq $Old) { Say-Warn "아까와 같은 계정입니다. 브라우저에서 $($t.Site) 를 로그아웃한 뒤 다시 고르세요."; return }
    if ($now -and $now -eq $left) { Say-Warn "새 로그인이 안 되고, 전에 담아 둔 다른 계정($now)으로 이어져 있습니다. 다시 고르세요."; return }
    if ($now) { Say-Ok "로그인 완료 — 지금 계정: $now" }
    else { Say-Ok '로그인 완료'; Say-Info '이 도구는 계정 이름을 알려 주지 않습니다. 브라우저에서 승인한 계정이 맞는지 확인하세요.' }
    if ($Key -eq 'github') { Update-GitIdentity }
}

# ═══ 시작 ═══
# 지금 창에 없는 설치 경로를 뒤에 보탠다 (방금 깐 도구도 찾게)
$have = @($env:Path -split ';')
foreach ($s in 'User', 'Machine') {
    foreach ($p in ("$([Environment]::GetEnvironmentVariable('Path', $s))" -split ';')) { if ($p -and $have -notcontains $p) { $have += $p } }
}
$env:Path = ($have | Where-Object { $_ }) -join ';'

Say ''
Say '  ═══ 호야 계정 바꾸기 ═══' 'Green'
Say '  로그인 계정만 바꿉니다. 프로그램·설정·작업 파일은 건드리지 않습니다.' 'Gray'
Say '  열려 있는 Claude·Codex 창은 먼저 닫아 주세요.' 'Yellow'

while ($true) {
    Say ''
    Say '  지금 계정을 확인하는 중… (몇 초 걸려요)' 'DarkGray'
    $list = @()
    foreach ($k in $Tools.Keys) {
        $t = $Tools[$k]
        if (-not (Test-Cmd $t.Exe)) { continue }
        $in = [bool](& $t.Test)
        $list += @{ Key = $k; Name = $t.Name; In = $in; Account = $(if ($in) { Get-Account $t } else { '' }) }
    }
    if (-not $list) { Say-Warn '바꿀 도구가 없습니다. 설치 키트로 먼저 설치하세요.'; break }
    Say ''
    for ($i = 0; $i -lt $list.Count; $i++) {
        $x = $list[$i]
        $state = if (-not $x.In) { '로그인 안 됨' } elseif ($x.Account) { $x.Account } else { '로그인됨 (계정 이름은 안 보임)' }
        Say ("    {0}. {1,-16} {2}" -f ($i + 1), $x.Name, $state)
    }
    Say ''
    if ($DryRun) { Say '  [미리보기] 아무것도 바꾸지 않았습니다.' 'Cyan'; break }
    $a = "$(Read-Host '  바꿀 번호 (여러 개는 1 3, 전부는 a, 끝내려면 Enter)')".Trim()
    if (-not $a) { break }
    if ($a -match '^(a|A|ㅁ|전부)$') { $pick = $list }
    elseif ($a -match '^[1-9][1-9\s,]*$') {
        $nums = @([regex]::Matches($a, '\d') | ForEach-Object { [int]$_.Value } | Select-Object -Unique)
        if (@($nums | Where-Object { $_ -gt $list.Count })) { Say-Warn '목록에 있는 번호만 넣어 주세요.'; continue }
        $pick = @($nums | ForEach-Object { $list[$_ - 1] })
    } else { Say-Warn '목록에 있는 번호만 넣어 주세요.'; continue }

    Say ''
    Say-Warn '먼저 브라우저에서 아래 사이트를 로그아웃하세요. 안 하면 예전 계정으로 또 연결됩니다.'
    foreach ($x in $pick) { Say-Info "· $($Tools[$x.Key].Site)" }
    if (@($pick | Where-Object { $_.Key -in @('vercel', 'supabase') })) { Say-Info '· 구글·GitHub 버튼으로 로그인한다면 그쪽 계정도 확인하세요.' }
    if (-not (Ask-YesNo '로그아웃했으면 Enter (그만두려면 n)' $true)) { continue }
    foreach ($x in $pick) { Switch-Account $x.Key $x.In $x.Account }
}
Say ''
Say '  끝났습니다. Herdr·VS Code 는 완전히 껐다가 다시 열어야 새 계정이 적용됩니다.' 'Green'
if (-not $DryRun) { [void](Read-Host '  Enter 를 누르면 닫힙니다') }
