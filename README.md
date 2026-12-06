# hwp-automation

한글(HWP/HWPX/HML) 문서를 PowerShell 스크립트 하나로 읽고, 변환하고, 양식을 채웁니다.
PC에 설치된 한컴오피스 한글을 COM으로 조종합니다. Claude Code 스킬로도 쓸 수 있습니다.

Read, convert and fill Hangul (HWP/HWPX/HML) documents with a single PowerShell script,
by driving the locally installed Hancom Office Hangul through COM. Works as a Claude Code skill too.

## 다른 도구와 무엇이 다른가 / How it differs

한글 문서를 **파일 형식으로 직접 읽고 쓰는** 좋은 도구가 이미 있습니다.
[kordoc](https://github.com/chrisryugj/kordoc)(읽기·표 구조·양식 채우기), [hwpxskill](https://github.com/Canine89/hwpxskill)(서식 보존 HWPX 편집),
[hwp-mcp](https://github.com/treesoop/hwp-mcp)(한글 없이 동작) 등입니다. 문서 내용 읽기는 이 도구들이 더 낫습니다.

이 스크립트는 반대로 **설치된 진짜 한글 프로그램**을 씁니다. 그래서 다음이 필요할 때 함께 쓰면 좋습니다.
- **실제 모양 확인:** 한글이 그린 그대로 쪽마다 PNG로 뽑습니다. 다른 도구로 채운 결과가 깨졌는지, 쪽이 넘쳤는지 확인할 때 씁니다.
- **안전한 형식 변환:** HWP ↔ HWPX ↔ HWPML 변환을 한글이 직접 하므로 손실이 가장 적습니다.
- **COM 자동화의 함정 처리:** 아래 "해결하는 문제"를 참고하세요.

Great format-level tools already exist (kordoc, hwpxskill, hwp-mcp) and are better for reading content.
This script instead drives the **real installed Hangul**, so use it alongside them for pixel-accurate page renders
and lossless HWP/HWPX/HWPML conversion. Windows + Hancom Office only.

## 할 수 있는 일 / Actions

| `-Action` | 결과 / Output |
|---|---|
| `text` | 본문 텍스트 `.txt` (UTF-8) / plain text |
| `png` | 쪽마다 PNG (`<이름>_pages\p01.png…`) / one PNG per page |
| `hml` | HWPML(XML) — 구조와 서식까지 고칠 때 / editable XML |
| `hwpx`, `hwp` | 형식 변환 (입력: .hwp/.hwpx/.hml) / format conversion |
| `fill` | 자리표시 글자 바꾸기 + 그림 넣기 → `<이름>_filled.hwp` / replace placeholders, insert images |

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\hwp.ps1 -Action text -In "양식.hwp"
powershell -NoProfile -ExecutionPolicy Bypass -File .\hwp.ps1 -Action fill -In "양식.hwp" -Map .\examples\map.json
```

## 이 스크립트가 해결하는 문제 / Pitfalls it handles

- **한글 경로에서 SaveAs가 멈춤:** 원본을 영문 임시 폴더(`%PUBLIC%\hwptmp`)에 복사해 처리합니다. 원본 파일은 바뀌지 않습니다.
  SaveAs hangs on non-ASCII paths, so work happens on a copy in an ASCII temp folder. The original is never modified.
- **창을 숨기면 저장이 멈춤:** 한글 창이 잠깐 보였다 닫힙니다. / A hidden window makes SaveAs hang, so the window is shown briefly.
- **사용자가 켜 둔 한글 창을 닫지 않음:** 스크립트가 새로 띄운 한글만 종료합니다. / Only quits Hangul if the script started it.
- **결과 덮어쓰기 방지:** 같은 이름이 있으면 멈춥니다. / Refuses to overwrite an existing output.

## 설치 / Setup

1. Windows + 한컴오피스 한글 (Hancom Office Hangul) 설치
2. 보안 모듈(선택, 권장): 한컴디벨로퍼 사이트에서 `FilePathCheckerModuleExample.dll`을 받은 뒤 등록합니다. 등록하면 "접근 허용" 팝업이 뜨지 않습니다.
   Optional: download `FilePathCheckerModuleExample.dll` from the Hancom developer site and register it to skip the access popup.
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 -Dll "C:\path\to\FilePathCheckerModuleExample.dll"
   ```
   실행 결과 첫 줄이 `security module: True`면 등록된 것입니다.

## fill용 map.json

```json
{ "text":   { "@@COMPANY@@": "Example Co." },
  "images": { "@@FIG1@@": { "path": "C:\\path\\to\\figure1.png", "width": 120 } } }
```
- `text`: 문서 전체에서 바꿉니다. / replaced everywhere.
- `images`: 처음 나온 자리표시 하나를 지우고 그 자리에 그림을 넣습니다. `width`는 mm, 높이는 원본 비율대로. / first match only, width in mm.
- 양식에 자리표시가 없으면 `hml`로 뽑아 XML을 고친 뒤 `-Action hwp -In x.hml`로 되돌립니다.

## Claude Code 스킬로 쓰기 / As a Claude Code skill

이 폴더를 `%USERPROFILE%\.claude\skills\hwp\`에 복사하면 됩니다. `SKILL.md`가 들어 있습니다.
Copy this folder to `%USERPROFILE%\.claude\skills\hwp\`.

## 알려진 한계 / Known limits

- PDF로 저장은 안 됩니다(SaveAs PDF 실패). / PDF export is not supported.
- 120초 넘게 응답이 없으면 멈춘 것입니다. 새로 생긴 `Hwp` 프로세스만 종료하세요. / If it hangs >120 s, kill only the new `Hwp` process.

## License

MIT. 한컴 보안 모듈 DLL은 이 저장소에 포함하지 않습니다(한컴 배포물). / Hancom's DLL is not redistributed here.
