#!/bin/bash
# java.sh: build the services (java/tinydroid) and the home screen and put them into the image. After every change of Java code.
. "$(dirname "$0")/env.sh"; cd "$R"; set -e; mkdir -p target
bash java/build.sh; RELEASE=1 bash tests/apk.sh apps/home target/home.apk target/tinydroid-api.jar
# what every start reads lies together, in our code and in that of the image
python3 tools/arrange.py target/tinydroid.dex
for i in "$SYS" "$WSYS"; do [ -d "$i/system" ] || continue; mkdir -p "$i/system/app"; cp --remove-destination target/tinydroid.dex "$i/system/framework/"; cp --remove-destination target/home.apk "$i/system/app/"; [ ! -d "$i/apex/com.android.i18n/etc/icu" ] || cp --remove-destination java/icu/translit66l.dat "$i/apex/com.android.i18n/etc/icu/"; python3 tools/arrange.py "$i"; done   # new files: a device that runs has the old ones mapped
