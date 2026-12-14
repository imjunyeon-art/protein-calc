#!/usr/bin/env bash
# protein-calc 정적 사이트 배포 스크립트
# 사용: bash deploy.sh [owner/repo]
#   - 저장소가 없으면 만들고(권한 필요), 있으면 그대로 사용합니다.
#   - main 브랜치로 푸시한 뒤 GitHub Pages 를 활성화하고 라이브 URL 을 확인합니다.
set -euo pipefail

REPO="${1:-imjunyeon-art/protein-calc}"
OWNER="${REPO%%/*}"
NAME="${REPO##*/}"
SITE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SITE_DIR"

# 1) 저장소 확인/생성
if ! gh repo view "$REPO" >/dev/null 2>&1; then
  echo "→ 저장소 $REPO 가 없어 생성합니다"
  gh repo create "$REPO" --public \
    --description "단백질 1g당·카페인 1mg당 가격 가성비 계산기 (정적 웹사이트)"
fi

# 2) 커밋 (개인정보 없는 커밋 아이덴티티)
if [ ! -d .git ]; then
  git init -q
  git add -A
  git -c user.name="$OWNER" -c user.email="$OWNER@users.noreply.github.com" \
      commit -q -m "단백질·카페인 가성비 계산기 정적 사이트"
  git branch -M main
  git remote add origin "https://github.com/$REPO.git"
else
  git add -A
  if ! git diff --cached --quiet; then
    git -c user.name="$OWNER" -c user.email="$OWNER@users.noreply.github.com" \
        commit -q -m "사이트 업데이트"
  fi
fi

# 3) 푸시
git push -u origin main

# 4) Pages 활성화 (이미 켜져 있으면 409 → 무시)
gh api -X POST "/repos/$REPO/pages" \
  -f "source[branch]=main" -f "source[path]=/" >/dev/null 2>&1 || true
gh api -X PUT "/repos/$REPO/pages" \
  -f "source[branch]=main" -f "source[path]=/" >/dev/null 2>&1 || true

# 5) 라이브 확인
URL="https://${OWNER,,}.github.io/${NAME}/"
echo "→ 라이브 URL: $URL"
for i in $(seq 1 30); do
  CODE=$(curl -s -o /dev/null -w "%{http_code}" "$URL" || true)
  echo "  시도 $i: HTTP $CODE"
  [ "$CODE" = "200" ] && break
  sleep 10
done
echo "완료: $URL"
