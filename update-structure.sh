#!/usr/bin/env bash
# STRUCTURE.md 자동 재생성기 (Process/Routine 2-카테고리 구조).
# 추적 범위: 폴더만, 날짜 프로젝트 폴더(`YYYY_MM_DD_…`)·프로젝트성 폴더 깊이까지.
#   = "코드 폴더"(이름 앞부분이 순수 숫자: 카테고리/도메인/단계/inbox하위/루틴버킷)는 재귀,
#     그 외(날짜폴더·이름폴더 = 프로젝트/루틴/결과)는 나열만 하고 내부는 추적 안 함.
# 골격이 실제로 바뀐 경우에만 다시 쓴다. 어느 엔진에서도 동일 실행 — 모델 중립.
cd "$(dirname "$0")" || exit 1
OUT="STRUCTURE.md"
TODAY="$(date +%Y-%m-%d)"

walk() {  # $1=경로  $2=들여쓰기
  find "$1" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | while read -r d; do
    local n code; n=$(basename "$d"); code="${n%%-*}"
    echo "$2$n/"
    if [[ "$code" =~ ^[0-9]+$ ]]; then   # 코드 폴더만 재귀(프로젝트/날짜/이름 폴더에서 멈춤)
      walk "$d" "$2  "
    fi
  done
}

gen() {
cat <<'HEADER'
# STRUCTURE.md — ~/work 구조 인덱스 (자동 생성)

> **용도**: 위치를 알 때 find/ls 전체 탐색 말고 이 파일을 먼저 읽는다 (탐색 토큰 절약).
> **자동 생성 파일 — 직접 편집 금지.** `update-structure.sh`가 구조 변경 시 재생성한다.
> **추적 범위**: 폴더만. 코드 폴더(카테고리/도메인/단계/inbox하위/루틴버킷)는 끝까지, **프로젝트·날짜·루틴 폴더는 나열만**(내부 미추적 → 필요하면 직접 `ls`).
> 규칙·철학 정본은 README.md·AGENTS.md.

## 넘버링 즉시 해석 (자릿수 = 위치)
- 카테고리(폴더): **0**=parking · **1**=process(생애주기형) · **2**=routine(반복업무형)
- 도메인 폴더 = `[카테고리][도메인]`: 예 `11-research`(process·research), `21-research`(routine·research). 도메인 **1**=research **2**=business **3**=personal
- Process 단계코드 = `[카테고리][도메인][단계]` 3자리: 단계 **0**ref **1**inbox **2**action **3**result **4**share / inbox 하위 4자리: **1**new **2**renewal
  - 예: `110`=process·research·reference · `112`=action · `1311`=process·personal·inbox·new
- Routine 버킷코드 = `[카테고리][도메인][버킷]` 3자리: **0**routines(양식·작업공간) **1**outputs(결과) → 예 `210`=routine·research·routines
- 프로젝트/결과 폴더 = `YYYY_MM_DD_이름`(생성일 순). 루틴 폴더 = 기능명(날짜 없음).
HEADER
echo
echo "최종 자동 갱신: $TODAY"
echo
echo '## 현재 배치 (폴더만)'
echo '```'
for cat in 0-parking 1-process 2-routine; do
  [ -d "$cat" ] || continue
  echo "$cat/"
  walk "$cat" "  "
  echo
done
echo '```'
}

new="$(gen)"
if [ -f "$OUT" ] && diff <(grep -v '^최종 자동 갱신:' "$OUT" 2>/dev/null) <(printf '%s\n' "$new" | grep -v '^최종 자동 갱신:') >/dev/null 2>&1; then
  exit 0
fi
printf '%s\n' "$new" > "$OUT"
echo "✓ STRUCTURE.md 갱신 ($TODAY)"
