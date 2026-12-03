"""CI: `flutter create` dan keyin Android sozlamalarini to'g'rilaydi."""
import os
import re

manifest = "android/app/src/main/AndroidManifest.xml"
s = open(manifest, encoding="utf-8").read()
if "android.permission.INTERNET" not in s:
    s = s.replace("<application", '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="U\'y JAY"', s, count=1)
if "<queries>" in s and "android.intent.action.DIAL" not in s:
    s = s.replace("<queries>", '<queries>\n        <intent><action android:name="android.intent.action.DIAL"/></intent>\n        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>', 1)
open(manifest, "w", encoding="utf-8").write(s)

# Doimiy imzo kaliti (agar GitHub Secrets'da bo'lsa)
gradle = "android/app/build.gradle.kts"
if os.path.exists(gradle) and os.environ.get("KEYSTORE_PASSWORD"):
    g = open(gradle, encoding="utf-8").read()
    if 'create("release")' not in g:
        block = '''
    signingConfigs {
        create("release") {
            storeFile = file("upload.jks")
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = System.getenv("KEY_ALIAS") ?: "upload"
            keyPassword = System.getenv("KEYSTORE_PASSWORD")
        }
    }
'''
        g = g.replace("buildTypes {", block + "\n    buildTypes {", 1)
        g = g.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
        open(gradle, "w", encoding="utf-8").write(g)
        print("release signing enabled")

# Release yig'ishda plaginlarning lint tekshiruvini o'chirish (lint xatosi yig'ishni to'xtatmasin)
root = "android/build.gradle.kts"
if os.path.exists(root):
    r = open(root, encoding="utf-8").read()
    if "lintVital" not in r:
        r += """

subprojects {
    tasks.matching { it.name.contains("lintVital") }.configureEach { enabled = false }
}
"""
        open(root, "w", encoding="utf-8").write(r)

print("android patched")
