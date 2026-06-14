# 교안 — LLM 중심 파일 시스템을 직접 만들기

> 이 문서는 **빈 폴더에서 시작해** 이 프로젝트(file-system-creator)와 똑같은 구조를
> **골격 → 지침 → 자동화(훅) → 스킬** 순서로 따라 만들며 익히는 실습 교안이다.
> 각 모듈은 **목표 · 개념 · 실습(복붙) · 확인**으로 구성된다. 위에서부터 순서대로 따라가면 된다.
>
> 완성본(정답지)은 이 repo의 실제 파일들이다. 막히면 같은 이름의 파일을 열어 대조하라.

---

## 0. 학습 목표 & 사전 준비

### 무엇을 만드나
LLM(Claude Code·Gemini·Codex)이 **직접 읽고 작동하는 것을 전제로 설계된 파일 시스템**.
- 활동을 **생애주기형(Process)/반복업무형(Routine)** 2축 + 주차장으로 가르고,
- **Johnny-Decimal 넘버링**으로 폴더만 봐도 위치를 알게 하고,
- **구조 인덱스(STRUCTURE.md)를 자동 갱신**하고,
- **업무 절차를 스킬로** 박아 넣는다.

### 다 만들면 할 수 있는 것
| 능력 | 결과물 |
|------|--------|
| 어떤 파일이든 번호만 보고 위치 파악 | 골격 + 넘버링 |
| LLM이 규칙을 스스로 따름 | 지침 문서(README/AGENTS + 어댑터) |
| 폴더가 바뀌면 인덱스 자동 갱신 | `update-structure.sh` + 훅 |
| 수주/계약 폴더를 문답으로 생성 | `business-folder-creator` 스킬 |

### 사전 준비 (체크)
```bash
git --version       # 필수
python3 --version   # 훅이 사용 (macOS/Linux 기본 탑재)
gh --version        # 선택 (GitHub 푸시·스킬의 원격 생성에 사용)
```
- **에디터/엔진**: Claude Code(훅·스킬 자동 인식) 또는 Gemini/Antigravity/Codex(규칙 직접 실행).
- **OS**: macOS/Linux 권장(심링크 그대로 작동). Windows는 모듈 5의 심링크 주의 참고.

### 작업 폴더 만들기
```bash
mkdir -p ~/work && cd ~/work
git init        # 권장: 날짜 추론·이력 관리에 쓰인다
```
이후 모든 명령은 `~/work` 안에서 실행한다.

---

## 모듈 1 — 골격 만들기 (구조 + 넘버링)

### 목표
빈 번호 폴더 골격을 세우고, **자릿수가 곧 위치**가 되는 넘버링을 손에 익힌다.

### 개념 — 넘버링이 좌표다
```
카테고리(1자리)   0=parking · 1=process(생애주기) · 2=routine(반복)
도메인 폴더 = [카테고리][도메인]   예) 11-research, 21-research
   도메인  1=research(개발·연구·지식)  2=business(회사운영)  3=personal(개인)
Process 단계 = [카테고리][도메인][단계] 3자리
   단계  0=reference 1=inbox 2=action 3=result 4=share   (inbox 하위 4자리: 1=new 2=renewal)
Routine 버킷 = [카테고리][도메인][버킷] 3자리
   버킷  0=routines(양식·작업공간)  1=outputs(결과)
```
→ `112` = process·research·action, `1311` = process·personal·inbox·new, `210` = routine·research·routines.
자릿수가 카테고리부터 인코딩되므로 **코드가 전역 유일**하다.

### 실습 — 골격 생성
Process(생애주기 5단계 × 3도메인):
```bash
cd ~/work
for d in 11-research 12-business 13-personal; do
  base="1-process/$d"; n="${d%%-*}"      # n = 11/12/13
  mkdir -p "$base/${n}0-reference" \
           "$base/${n}1-inbox/${n}11-new" "$base/${n}1-inbox/${n}12-renewal" \
           "$base/${n}2-action" "$base/${n}3-result" "$base/${n}4-share"
done
```
Routine(2버킷 × 3도메인) + 주차장:
```bash
for d in 21-research 22-business 23-personal; do
  base="2-routine/$d"; n="${d%%-*}"      # n = 21/22/23
  mkdir -p "$base/${n}0-routines" "$base/${n}1-outputs"
done
mkdir -p 0-parking
```
빈 폴더를 git이 보존하도록 `.gitkeep`을 심는다(리프 폴더마다):
```bash
find 0-parking 1-process 2-routine -type d -empty -exec touch {}/.gitkeep \;
```

### 확인
```bash
find 1-process 2-routine 0-parking -type d | sort | head
```
`1-process/11-research/111-inbox/1111-new` 같은 4자리 폴더까지 보이면 성공.
(정답지: 이 repo의 동일 경로들.)

---

## 모듈 2 — 지침 문서 설계 (정본 + 어댑터)

### 목표
LLM이 **스스로 규칙을 따르도록** 하는 문서 4종을 만든다. 핵심 설계 원칙: **정본은 1곳, 나머지는 가리키기만**.

### 개념 — 정본/어댑터 분리
```
정본(1벌, 엔진 중립)            어댑터(얇은 진입, 엔진별)
┌───────────────┐             ┌──────────────┐
│ README.md      │ 구조·넘버링  │ CLAUDE.md     │ Claude Code 진입
│ AGENTS.md      │ 작업·문서규칙│ GEMINI.md     │ Gemini/Antigravity 진입
└───────────────┘             └──────────────┘
        ▲                              │
        └──────── 가리키기(링크) ───────┘
```
- **중복 금지(drift 방지)**: 같은 규칙을 두 곳에 쓰지 않는다. 고칠 땐 정본 한 곳만.
- **진입 파일은 200줄 이하** 라우터로 유지(카파시 위키 단순화). 상세는 별도 .md로.

### 실습 A — README.md (구조 정본)
다음 **섹션 골격**으로 작성한다(전체 문장은 이 repo의 `README.md`를 정답지로 참고):
1. **문서 지도** — 어떤 정본이 어디 있는지 표
2. **최상위 2 카테고리 + 주차장** — process/routine/parking 정의
3. **도메인 3종** — research/business/personal 의미 (⚠️ "개발앱=research, 회사운영=business" 핵심 구분 명시)
4. **Process 5단계** — reference/inbox(new·renewal)/action/result/share 각 의미
5. **Routine 모델** — routines(작업공간)/outputs(결과) + "푸시" 개념
6. **넘버링** — 모듈 1의 좌표 규칙
7. **배치 규칙** — 새 항목을 어디 둘지 결정 순서

### 실습 B — AGENTS.md (작업 규칙 정본, 엔진 중립)
LLM이 작업할 때 지킬 규칙. 최소 5개 절(節):
- **§1 문서 작성 규칙** — 200줄·정본1곳·모범사례
- **§2 배치/넘버링·날짜 프리픽스·삭제이동 안전·단계이동 git 문답·구조 자동갱신**
  - 날짜 프리픽스: 프로젝트/콘텐츠 폴더는 `YYYY_MM_DD_이름`(생성일 순). 시스템 코드폴더·루틴 정의폴더는 예외.
  - **단계 간 이동 시 `.git` 유지/제거를 반드시 물어본다**(숨김폴더 과적재 방지).
- **§3 파일찾기 규약** — 검색 전 범위 확인(대상·매칭) → 검색 → 클릭 링크로 후보 제시
- **§4 Routine 푸시 프로토콜** — "푸시해" 시 결과를 outputs로
- **§5 비즈니스 폴더 생성** — 모듈 5 스킬과 동일 절차(엔진 중립본)

### 실습 C — 어댑터 (CLAUDE.md / GEMINI.md)
**얇게.** 정본을 가리키는 라우터만. CLAUDE.md 뼈대:
```markdown
# CLAUDE.md — ~/work 에이전트 진입점
> 얇은 라우터다. 상세는 링크된 파일에, 여기선 가리키기만. 200줄 이하 유지.

## 이 워크스페이스
구조·배치·단계의미 정본은 → README.md
- 1-process(생애주기) · 2-routine(반복) · 0-parking(미분류)
- 배치 알아야 하면 → STRUCTURE.md 먼저 읽기 (전체 탐색 금지)

## 에이전트가 지킬 핵심 (상세 → AGENTS.md)
1. 배치는 README "배치 규칙"대로
2. 넘버링 Johnny-Decimal …
3. 단계 간 이동 시 .git 유지/제거 반드시 문답
4~7. 파일찾기·푸시·비즈니스 폴더 스킬 …

## 링크
- README.md / AGENTS.md / GEMINI.md / STRUCTURE.md / CHANGELOG.md
```
GEMINI.md도 같은 형제로(엔진명만 바꿔). **두 어댑터는 정본을 가리킬 뿐이라 동기화 불필요.**

### 확인
- README/AGENTS만 읽고 "새 계약 폴더는 어디 두나?"에 답할 수 있는가? → `1-process/12-business/121-inbox`
- 같은 규칙이 두 파일에 중복 서술돼 있지 않은가?

---

## 모듈 3 — 구조 인덱스 자동화 (`update-structure.sh`)

### 목표
폴더가 바뀌면 `STRUCTURE.md`(현재 배치 인덱스)를 **자동 재생성**하는 스크립트를 만든다.
LLM이 매번 `find/ls`로 전체 탐색하지 않고 이 파일만 읽으면 되게 — **탐색 토큰 절약**.

### 개념 — "코드 폴더만 재귀"
인덱스는 **시스템 코드 폴더**(이름 앞이 순수 숫자: 카테고리/도메인/단계/inbox하위/루틴버킷)는 끝까지 따라가고,
**날짜·이름 폴더(=실제 프로젝트/결과/루틴)** 는 나열만 하고 내부는 안 들어간다. 그래야 인덱스가 골격 지도로 유지된다.

### 실습 — 스크립트 작성
`~/work/update-structure.sh`:
```bash
#!/usr/bin/env bash
# STRUCTURE.md 자동 재생성기. 코드 폴더(숫자 시작)만 재귀, 그 외는 나열만. 멱등.
cd "$(dirname "$0")" || exit 1
OUT="STRUCTURE.md"
TODAY="$(date +%Y-%m-%d)"

walk() {  # $1=경로 $2=들여쓰기
  find "$1" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | while read -r d; do
    local n code; n=$(basename "$d"); code="${n%%-*}"
    echo "$2$n/"
    if [[ "$code" =~ ^[0-9]+$ ]]; then   # 코드 폴더만 재귀
      walk "$d" "$2  "
    fi
  done
}

gen() {
  echo "# STRUCTURE.md — ~/work 구조 인덱스 (자동 생성, 직접 편집 금지)"
  echo
  echo "최종 자동 갱신: $TODAY"
  echo
  echo '## 현재 배치 (폴더만)'
  echo '```'
  for cat in 0-parking 1-process 2-routine; do
    [ -d "$cat" ] || continue
    echo "$cat/"; walk "$cat" "  "; echo
  done
  echo '```'
}

new="$(gen)"
# 날짜 줄 빼고 비교 → 골격이 실제로 바뀐 경우에만 다시 쓴다(멱등)
if [ -f "$OUT" ] && diff <(grep -v '^최종 자동 갱신:' "$OUT") <(printf '%s\n' "$new" | grep -v '^최종 자동 갱신:') >/dev/null 2>&1; then
  exit 0
fi
printf '%s\n' "$new" > "$OUT"
echo "✓ STRUCTURE.md 갱신 ($TODAY)"
```
> 이 repo의 `update-structure.sh`는 같은 로직에 넘버링 해설 헤더가 더 붙은 완성본이다. 정답지로 참고.

### 확인
```bash
cd ~/work && bash update-structure.sh && head -20 STRUCTURE.md
```
- 골격 트리가 STRUCTURE.md에 찍히면 성공.
- 한 번 더 실행 → "갱신" 메시지가 **안** 떠야 정상(멱등). 폴더 하나 만들고 다시 실행하면 그때만 갱신.

---

## 모듈 4 — 훅 연결 (Claude Code 자동 실행)

### 목표
Claude Code에서 **폴더를 바꾸는 Bash 명령(mkdir/mv/rm…)이 끝나면 자동으로** 모듈 3 스크립트가 돌게 한다.
(타 엔진은 훅이 없으니 AGENTS 규칙대로 스크립트를 직접 실행 — 모델 중립 유지.)

### 개념 — PostToolUse 훅
Claude Code는 도구 실행 후 `settings.json`에 등록된 훅을 호출한다. Bash 도구가 끝날 때마다
훅 스크립트가 명령 내용을 받아, 구조 변경 명령일 때만 인덱스 재생성을 트리거한다.

### 실습 A — 훅 스크립트
`~/work/.claude/hooks/on-bash.sh`:
```bash
#!/usr/bin/env bash
# PostToolUse(Bash) 훅: 구조 변경 명령일 때만 STRUCTURE.md 재생성.
input=$(cat)
cmd=$(printf '%s' "$input" | python3 -c "import sys,json
try:
    print(json.load(sys.stdin).get('tool_input',{}).get('command',''))
except Exception:
    pass" 2>/dev/null)

if printf '%s' "$cmd" | grep -qE '(^|[;&| ])(mkdir|rmdir|mv|cp|rm)([ ]|$)'; then
  bash "${CLAUDE_PROJECT_DIR:-.}/update-structure.sh" >/dev/null 2>&1
fi
exit 0
```
> `${CLAUDE_PROJECT_DIR:-.}` — Claude Code가 넣어주는 프로젝트 경로. 덕분에 **어디서 클론해도 휴대용**.

### 실습 B — 훅 등록
`~/work/.claude/settings.json`:
```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command",
            "command": "bash \"${CLAUDE_PROJECT_DIR:-.}/.claude/hooks/on-bash.sh\"" }
        ]
      }
    ]
  }
}
```
실행권한 부여:
```bash
chmod +x ~/work/update-structure.sh ~/work/.claude/hooks/on-bash.sh
```

### 확인
- Claude Code로 이 프로젝트를 열면 **훅 신뢰(승인) 프롬프트가 1회** 뜬다 → 승인.
- 아무 `mkdir 0-parking/test` 후 STRUCTURE.md의 "최종 자동 갱신" 날짜가 갱신되면 성공. (`rmdir`로 정리)
- 타 엔진에서는 훅이 안 도니, 구조 바꾼 뒤 `bash update-structure.sh`를 직접 실행.

---

## 모듈 5 — 스킬 제작 (`business-folder-creator`)

### 목표
"비즈니스(수주/계약) 폴더 만들어줘" 했을 때 **문답으로 폴더명·git·커밋 규칙을 세우는** 스킬을 만들고,
한 실본체를 **두 엔진이 공유**(심링크)하게 한다.

### 개념 — 스킬 + 심링크 공유
```
.agents/skills/business-folder-creator/SKILL.md   ← 실본체(엔진 중립)
.claude/skills/business-folder-creator  ──심링크──▶ ../../.agents/skills/business-folder-creator
```
한 벌만 관리하고 Claude는 심링크로 본다 → **drift 없음**. 절차 정본은 AGENTS §5와 동일.

### 실습 A — SKILL.md 작성
`~/work/.agents/skills/business-folder-creator/SKILL.md`:
```markdown
---
name: business-folder-creator
description: "Use when creating a BUSINESS (수주·계약) project folder under 1-process/12-business/. Triggers: 비즈니스 폴더 만들어, 수주/계약 프로젝트 시작, 12에 폴더 만들어. Also drives commit messages for these folders. NOT for research/personal."
user-invocable: true
allowed-tools: [Read, Write, Edit, Bash, AskUserQuestion]
---

# business-folder-creator — 비즈니스 폴더 크리에이터

## 작동 범위 (제한)
- `1-process/12-business/` 하위에서만 작동(신규=121-inbox, 진행=122-action).
- 그 밖이면 "비즈니스 전용"이라 안내하고 중단.

## 진행 원칙
한 번에 한 가지만 묻는다. 이미 준 정보는 건너뛴다.

## 1단계 — 폴더명 `YYYY_MM_DD_발주자_계약명_생성자`
발주자→계약명→생성자→날짜(기본 오늘) 순. 필드 내 공백은 `-`, 구분은 `_`.

## 2단계 — git 관리 여부·위치
로컬(`git init`) / GitHub(`gh repo create …`) / 기타 원격(URL).

## 3단계 — 커밋 태그 분류
예: 도면/문서/엑셀/사진·현장/발주자제공자료. 폴더 루트 `_project.md`에 기록.

## 4단계 — 커밋 헬퍼
태그 선택 → 제목(한글25/영문50자 이내) → 본문. 메시지 = `[태그] 제목` + 본문.
```
> 전체 완성본(`_project.md` 양식·Quick Reference 포함)은 이 repo의 동일 SKILL.md를 참고.

### 실습 B — 심링크로 Claude에 노출
```bash
cd ~/work
mkdir -p .claude/skills
ln -s ../../.agents/skills/business-folder-creator .claude/skills/business-folder-creator
```

### 확인
```bash
ls -l ~/work/.claude/skills/business-folder-creator   # → ../../.agents/... 심링크 표시
```
- Claude Code에서 "12에 비즈니스 폴더 만들어줘" → 발주자부터 한 단계씩 물으면 성공.
- **Windows**: 심링크가 깨지면 `git config --global core.symlinks true` 후 재클론하거나 실본체를 복사.

---

## 모듈 6 — 검증 & 마무리

### 통합 검증 체크리스트
```bash
cd ~/work
# 1) 골격
find 1-process 2-routine 0-parking -type d | wc -l        # 충분한 수의 폴더
# 2) 자동화 멱등
bash update-structure.sh; bash update-structure.sh         # 두 번째는 무출력
# 3) 구조 변경 → 갱신
mkdir 0-parking/_t && bash update-structure.sh && rmdir 0-parking/_t
# 4) 스킬 심링크
test -L .claude/skills/business-folder-creator && echo "skill link OK"
```

### 문서 자기점검 (모듈 2 원칙)
- [ ] 진입 파일(README/AGENTS/CLAUDE/GEMINI) 각 200줄 이하인가
- [ ] 같은 규칙이 두 곳에 중복되지 않는가(정본 1곳)
- [ ] CLAUDE.md/GEMINI.md는 정본을 가리키기만 하는가

### (선택) 공유 — GitHub 푸시
실제 데이터 없이 **골격·규칙·스킬만** 올리려면 `.gitignore`로 프로젝트 데이터를 제외하고 푸시한다.
```bash
git add -A && git commit -m "init: LLM 중심 파일 시스템 골격"
gh repo create <이름> --private --source=. --push
```
> 데이터를 빼고 골격만 공유하는 방법은 이 repo의 README "이 프레임워크 복제·셋업" 절을 참고.

---

## 부록 A — 빠른 참조 (넘버링 치트시트)
| 코드 | 의미 |
|------|------|
| `110` | process·research·reference |
| `112` | process·research·action |
| `1311` | process·personal·inbox·new |
| `121-inbox` | process·business·inbox (신규 수주 기본 위치) |
| `210` | routine·research·routines(작업공간) |
| `211` | routine·research·outputs(결과) |

## 부록 B — 트러블슈팅
| 증상 | 원인 / 해결 |
|------|-------------|
| 훅이 안 돈다 | Claude Code 훅 신뢰 미승인 → 재오픈해 승인. 타 엔진은 훅 없음(직접 실행) |
| STRUCTURE.md가 안 바뀐다 | 멱등 정상. 골격이 실제로 바뀌어야 갱신됨 |
| 인덱스에 프로젝트 내부까지 찍힘 | 폴더명이 숫자로 시작(코드 폴더로 오인). 날짜/이름 폴더는 `YYYY_MM_DD_`나 일반명으로 |
| 심링크 깨짐(Windows) | `git config --global core.symlinks true` 후 재클론, 또는 실본체 복사 |
| `python3 not found` | 훅이 명령 파싱에 사용. python3 설치 또는 훅의 파서를 환경에 맞게 교체 |

## 부록 C — 모듈 ↔ 결과 파일 대응 (정답지)
| 모듈 | 만든 것 | 이 repo의 정답지 |
|------|---------|------------------|
| 1 | 골격 36폴더 | `0-parking` `1-process` `2-routine` |
| 2 | 지침 4종 | `README.md` `AGENTS.md` `CLAUDE.md` `GEMINI.md` |
| 3 | 인덱스 자동화 | `update-structure.sh` `STRUCTURE.md` |
| 4 | 훅 | `.claude/settings.json` `.claude/hooks/on-bash.sh` |
| 5 | 스킬 | `.agents/skills/business-folder-creator/SKILL.md` (+ `.claude/skills/` 심링크) |

---

*완성하면 이 repo와 동일한 "운영 방식"을 갖춘 LLM 중심 파일 시스템이 된다. 데이터만 비어 있을 뿐이다.*
