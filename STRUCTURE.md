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

최종 자동 갱신: 2026-06-15

## 현재 배치 (폴더만)
```
0-parking/

1-process/
  11-research/
    110-reference/
    111-inbox/
      1111-new/
      1112-renewal/
    112-action/
    113-result/
    114-share/
  12-business/
    120-reference/
    121-inbox/
      1211-new/
      1212-renewal/
    122-action/
    123-result/
    124-share/
  13-personal/
    130-reference/
    131-inbox/
      1311-new/
      1312-renewal/
    132-action/
    133-result/
    134-share/

2-routine/
  21-research/
    210-routines/
    211-outputs/
  22-business/
    220-routines/
    221-outputs/
  23-personal/
    230-routines/
    231-outputs/

```
