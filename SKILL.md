---
name: hwp
description: 한글(HWP/HWPX/HML) 문서 읽기·변환·채우기. PC에 설치된 한글 프로그램(COM)을 스크립트로 조종한다. "hwp 읽어줘", "한글 파일 내용", "양식 채워줘", "hwp를 hwpx로", "한글 문서 쪽 이미지" 같은 요청이나 .hwp/.hwpx 파일이 나오면 사용. Read, convert and fill Hangul documents.
allowed-tools: PowerShell, Bash, Read, Write
---

모든 작업은 `hwp.ps1` 하나로 한다. 원본은 영문 임시 폴더에 복사해서 처리하므로 바뀌지 않는다. 결과는 원본 옆에 저장되고, 같은 이름이 있으면 멈춘다(새 이름을 줄 것).

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\skills\hwp\hwp.ps1" -Action <동작> -In "<파일>" [-Out "<결과>"] [-Map "<map.json>"]
```

| 동작 | 결과 |
|---|---|
| `text` | 본문 텍스트 `.txt`. 내용 파악은 이걸 Read |
| `png` | 쪽마다 `p01.png…` 폴더. 모양 확인은 이걸 Read |
| `hml` | HWPML(XML). 구조·서식까지 고칠 때 |
| `hwpx` / `hwp` | 형식 변환 |
| `fill` | map.json으로 자리표시 치환 + 그림 삽입 (README 참고) |

## 주의
- 한글 창이 잠깐 보였다가 닫힌다(숨기면 저장할 때 멈춤). 사용자가 켜 둔 한글 창은 닫지 않는다.
- 출력 첫 줄 `security module: False`면 접근 확인 팝업이 뜰 수 있으니 사용자에게 알리고 README의 설치 2단계를 안내한다.
- PDF 변환은 지원하지 않는다.
- 결과의 `pages:` 수가 갑자기 늘면 png로 확인한다.
- 120초 넘게 응답이 없으면 `Get-Process Hwp`로 새로 생긴 프로세스만 종료하고 사용자에게 알린다.
