#!/bin/zsh
# Record the App Review walkthrough on a physical iPhone (Apple Guideline 2.1 asks for a
# screen recording on a physical device that starts at app launch).
#
#   scripts/record_review_walkthrough.sh <device-udid> [out.mp4]
#
# Needs: the iPhone paired with this Mac (Wi-Fi or cable), unlocked, screen on;
# .env with ASC_DEMO_USER / ASC_DEMO_PASSWORD and the ASC API key; a prior
#   xcodebuild build-for-testing ... -derivedDataPath build/devtest
# The walkthrough is TIALMSUITests/ReviewWalkthroughUITests. The recording is made by
# `xcrun devicectl device capture screen-record`, i.e. the device's own screen.
set -euo pipefail
cd "$(dirname "$0")/.."
DEV=${1:?device udid}
OUT=${2:-build/review-walkthrough.mp4}
set -a; source .env; set +a

echo "Waiting for $DEV to be available and unlocked..."
for i in {1..120}; do
  if xcrun devicectl list devices 2>/dev/null | grep "$DEV" | grep -q "available" &&
     xcrun devicectl device info lockState --device "$DEV" 2>/dev/null | grep -q "passcodeRequired: false"; then
    break
  fi
  sleep 5
  [[ $i == 120 ]] && { echo "Device not ready after 10 minutes"; exit 2; }
done
echo "Device ready."

XCTESTRUN=$(ls build/devtest/Build/Products/*.xctestrun | head -1)
rm -f "$OUT"
xcrun devicectl device capture screen-record --device "$DEV" --destination "$PWD/$OUT" --codec h264 &
REC=$!
sleep 4

set +e
TEST_RUNNER_TIA_WALKTHROUGH=1 TEST_RUNNER_TIA_REVIEW_EMAIL="$ASC_DEMO_USER" TEST_RUNNER_TIA_REVIEW_CODE="$ASC_DEMO_PASSWORD" \
  xcodebuild test-without-building -xctestrun "$XCTESTRUN" -destination "id=$DEV" \
  -only-testing:TIALMSUITests/ReviewWalkthroughUITests > build/review-walkthrough-test.log 2>&1
STATUS=$?
set -e

sleep 2
kill -INT $REC 2>/dev/null || true
wait $REC 2>/dev/null || true
grep -E "Executed|error:|TEST (SUCC|FAIL)" build/review-walkthrough-test.log | head -5
ls -l "$OUT"
exit $STATUS
