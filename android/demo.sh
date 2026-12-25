set -eu
trap 'adb exec-out screencap -p > final.png; adb logcat -d | grep -Ei "chromium|AndroidRuntime" > debug.txt || true' EXIT
adb install Hey-Granny.apk
adb shell wm size 1080x2160
adb shell wm density 400
adb shell am start -W -n in.heygranny.family/app.granny.Main
sleep 5
adb exec-out screencap -p > home.png
adb shell screenrecord --time-limit 26 --bit-rate 4000000 /sdcard/demo.mp4 &
pid=$!
sleep 3
adb shell input swipe 530 1750 530 390 700
sleep 2
tap(){
 adb shell uiautomator dump /sdcard/ui.xml
 adb pull /sdcard/ui.xml ui.xml
 coords=$(python3 - "$1" <<'PY'
import re,sys,xml.etree.ElementTree as E
for el in E.parse('ui.xml').iter('node'):
 if sys.argv[1] in el.get('text','')+el.get('content-desc',''):
  a,b,c,d=map(int,re.findall(r'\d+',el.get('bounds')))
  print((a+c)//2,(b+d)//2)
  break
else: raise Exception(sys.argv[1])
PY
 )
 adb shell input tap $coords
}
tap 'Try a sample'
sleep 3
tap 'Review message'
sleep 4
adb exec-out screencap -p > review.png
tap 'Go back'
adb shell input swipe 530 400 530 1870 600
wait $pid
adb pull /sdcard/demo.mp4 .
