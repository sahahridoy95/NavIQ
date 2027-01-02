"""Drives the app on an emulator, saves README screenshots and fails on a crash."""
import os, re, subprocess, sys, time, xml.etree.ElementTree as ET

OUT = 'docs/screenshots'
os.makedirs(OUT, exist_ok=True)


def adb(*args):
    return subprocess.run(['adb', *args], capture_output=True, timeout=120).stdout


def shot(name, wait=6):
    time.sleep(wait)
    png = adb('exec-out', 'screencap', '-p')
    if not png.startswith(b'\x89PNG'):
        print('no picture for', name, flush=True)
        return
    with open(f'{OUT}/{name}.png', 'wb') as f:
        f.write(png)
    print('shot', name, flush=True)


def tap(label):
    """Taps the element whose accessibility label contains [label]."""
    for _ in range(4):
        adb('shell', 'uiautomator', 'dump', '/sdcard/ui.xml')
        xml = adb('exec-out', 'cat', '/sdcard/ui.xml').decode('utf-8', 'ignore')
        try:
            for node in ET.fromstring(xml).iter('node'):
                text = f"{node.get('content-desc')} {node.get('text')}"
                if label in text:
                    x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
                    adb('shell', 'input', 'tap', str((x1 + x2) // 2), str((y1 + y2) // 2))
                    return True
        except ET.ParseError:
            pass
        time.sleep(3)
    print('not found:', label)
    return False


def back():
    adb('shell', 'input', 'keyevent', 'KEYCODE_BACK')
    time.sleep(2)


adb('install', '-r', '-g', sys.argv[1])
adb('emu', 'geo', 'fix', '90.4125', '23.7337')
adb('logcat', '-c')
log = open('logcat.txt', 'wb')
logger = subprocess.Popen(['adb', 'logcat'], stdout=log, stderr=log)
adb('shell', 'am', 'start', '-n', 'com.naviq.app/.MainActivity')
time.sleep(25)
adb('emu', 'geo', 'fix', '90.4126', '23.7338')
shot('1-map', 15)
if tap('হাসপাতাল'):
    shot('2-nearby', 20)
    back()
if tap('আবহাওয়া') or tap('°'):
    shot('3-weather', 10)
    back()
if tap('জরুরি'):
    shot('4-sos', 3)
    back()
if tap('লেয়ার'):
    if tap('স্যাটেলাইট'):
        back()
        shot('5-satellite-3d', 30)
if tap('লাইভ ট্র্যাকিং'):
    for i in range(6):
        adb('emu', 'geo', 'fix', f'{90.4126 + i * 0.0002:.4f}', '23.7338')
        time.sleep(3)
    shot('6-live', 8)

logger.kill()
log.close()
lines = open('logcat.txt', encoding='utf-8', errors='ignore').read().splitlines()
seen = [l for l in lines if re.search(r'FATAL EXCEPTION|Fatal signal|E flutter|E AndroidRuntime|Process com.naviq.app|ANR in', l)]
print('\n'.join(seen[-60:]))
if any('com.naviq.app' in l and ('FATAL' in l or 'has died' in l or 'Process:' in l) for l in lines):
    sys.exit(1)
