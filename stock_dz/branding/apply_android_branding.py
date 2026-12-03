"""Applies the Stock DZ branding to the generated android/ folder.

android/ is not stored in the repository (CI creates it with `flutter create`),
so everything Android-specific lives in branding/android and is copied here:
launcher icons, the home-screen widget, and a MainActivity that carries the
widget buttons into the app. Safe to run twice.
"""
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / 'branding' / 'android'
APP = ROOT / 'android' / 'app'
MAIN = APP / 'src' / 'main'

# 1. Package (namespace) of the generated project.
gradle = next((p for p in (APP / 'build.gradle.kts', APP / 'build.gradle') if p.exists()), None)
if gradle is None:
    sys.exit('android/app/build.gradle(.kts) not found')
match = re.search(r'namespace\s*=?\s*"([^"]+)"', gradle.read_text())
if not match:
    sys.exit('namespace not found in ' + gradle.name)
package = match.group(1)
print('package:', package)

# 2. Resources: icons, widget layout/drawables/xml.
shutil.copytree(SRC / 'res', MAIN / 'res', dirs_exist_ok=True)

# 3. Kotlin sources: drop the template MainActivity, write ours + the widget.
for old in list(MAIN.rglob('MainActivity.kt')) + list(MAIN.rglob('MainActivity.java')):
    old.unlink()
target = MAIN / 'kotlin' / pathlib.Path(*package.split('.'))
target.mkdir(parents=True, exist_ok=True)
for template in (SRC / 'kotlin').glob('*.kt.tmpl'):
    code = template.read_text().replace('__PACKAGE__', package)
    (target / template.name.removesuffix('.tmpl')).write_text(code)

# 4. Manifest: app name + widget receiver.
manifest = MAIN / 'AndroidManifest.xml'
text = manifest.read_text()
text = re.sub(r'android:label="[^"]*"', 'android:label="Stock DZ"', text, count=1)
if 'StockWidgetProvider' not in text:
    receiver = (
        '    <receiver android:name=".StockWidgetProvider" android:exported="true">\n'
        '            <intent-filter>\n'
        '                <action android:name="android.appwidget.action.APPWIDGET_UPDATE"/>\n'
        '            </intent-filter>\n'
        '            <meta-data android:name="android.appwidget.provider"\n'
        '                android:resource="@xml/stockdz_widget_info"/>\n'
        '        </receiver>\n    '
    )
    text = text.replace('</application>', receiver + '</application>', 1)
manifest.write_text(text)
print(text)
