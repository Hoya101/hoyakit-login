# 호야 계정 바꾸기

이미 깔린 도구의 **로그인 계정만** 바꾸는 작은 도구입니다. 프로그램을 설치하지 않습니다. (컴퓨터 이름이 한글인 윈도우는 Vercel 이 멈추므로, 물어보고 작은 보정 파일만 만듭니다)

대상: Claude Code · GitHub · Vercel · Supabase · Codex(ChatGPT) — 깔린 것만 목록에 나옵니다.

## 실행

**윈도우** (PowerShell 에 붙여 넣기)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -c "irm https://github.com/Hoya101/hoyakit-login/releases/latest/download/login.ps1 -OutFile ([IO.Path]::GetTempPath()+'hoyalogin.ps1') -ErrorAction Stop; & ([IO.Path]::GetTempPath()+'hoyalogin.ps1')"
```

**맥** (터미널에 붙여 넣기)

```bash
/bin/bash -c "$(curl -fsSL https://github.com/Hoya101/hoyakit-login/releases/latest/download/login.sh)"
```

## 쓰는 법

1. 열려 있는 Claude·Codex 창을 닫습니다.
2. 목록에서 바꿀 번호를 넣습니다. 여러 개는 `1 3`, 전부는 `a`.
3. 화면에 나온 사이트를 **브라우저에서 먼저 로그아웃**하고 Enter. 안 하면 예전 계정으로 또 연결됩니다.
4. 브라우저에서 새 계정으로 승인합니다.
5. 목록에 새 계정이 보이면 Enter 로 끝내고, Herdr·VS Code 를 껐다가 다시 엽니다.

## 알아 둘 것

- 비밀번호·토큰을 보거나 저장하지 않습니다. 로그인은 각 도구의 공식 명령이 합니다.
- Supabase·Codex 는 계정 이름을 알려 주지 않아 "로그인됨" 으로만 보입니다.
- GitHub 를 바꾸면 커밋에 남는 이름·이메일도 바꿀지 묻습니다.
- 로그인은 이 컴퓨터에서만 지웁니다(GitHub 도구가 지원하는 판이면 다른 컴퓨터의 로그인은 그대로 둡니다).
- 브라우저, Claude·ChatGPT 데스크톱 앱, Aside 의 로그인은 바꾸지 않습니다.
- 옵션 `-DryRun`(맥은 `-- --dry-run`)은 지금 계정만 보여 줍니다.
