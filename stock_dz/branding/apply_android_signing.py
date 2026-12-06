#!/usr/bin/env python3
"""Signs the release APK with the shop's permanent key.

Why: Android only installs a new APK *over* the old app (keeping its data) when
both are signed with the same key. Without this step every CI run signs with a
different throw-away debug key, and updating means uninstalling = losing data.

Reads four values from the environment (GitHub secrets):
  ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS,
  ANDROID_KEY_PASSWORD (optional, defaults to the keystore password).
Without them the script does nothing and the build falls back to the debug key.
"""
import base64
import os
import pathlib
import sys

env = os.environ
keystore_b64 = env.get('ANDROID_KEYSTORE_BASE64', '').strip()
store_password = env.get('ANDROID_KEYSTORE_PASSWORD', '')
alias = env.get('ANDROID_KEY_ALIAS', '').strip()
key_password = env.get('ANDROID_KEY_PASSWORD', '') or store_password

if not (keystore_b64 and store_password and alias):
    print('::warning::Signing secrets missing: APK signed with a temporary debug key. '
          'Clients will NOT be able to update over their existing install (data loss).')
    sys.exit(0)

android = pathlib.Path('android')
app = android / 'app'
(app / 'release.keystore').write_bytes(base64.b64decode(keystore_b64))
(android / 'key.properties').write_text(
    f'storePassword={store_password}\n'
    f'keyPassword={key_password}\n'
    f'keyAlias={alias}\n'
    'storeFile=release.keystore\n'  # relative to android/app
)

kts = app / 'build.gradle.kts'
groovy = app / 'build.gradle'

if kts.exists():
    gradle = kts
    text = gradle.read_text()
    text = ('import java.util.Properties\n'
            'import java.io.FileInputStream\n\n' + text)
    props = '''val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) load(FileInputStream(file))
}

'''
    signing = '''signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    '''
    old_use = 'signingConfig = signingConfigs.getByName("debug")'
    new_use = 'signingConfig = signingConfigs.getByName("release")'
elif groovy.exists():
    gradle = groovy
    text = gradle.read_text()
    props = '''def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

'''
    signing = '''signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile file(keystoreProperties['storeFile'])
            storePassword keystoreProperties['storePassword']
        }
    }

    '''
    old_use = 'signingConfig signingConfigs.debug'
    new_use = 'signingConfig signingConfigs.release'
else:
    sys.exit('No android/app/build.gradle(.kts) found')

# Fail loudly instead of silently shipping a debug-signed APK.
for needle in ('android {', 'buildTypes {', old_use):
    if needle not in text:
        sys.exit(f'Cannot patch {gradle.name}: "{needle}" not found')

text = text.replace('android {', props + 'android {', 1)
text = text.replace('buildTypes {', signing + 'buildTypes {', 1)
text = text.replace(old_use, new_use, 1)
gradle.write_text(text)
print(f'{gradle.name} patched: release builds are signed with the permanent key.')
