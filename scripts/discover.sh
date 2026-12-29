#!/bin/bash
cd /connectiq
strip() { sed -e 's/<[^>]*>//g' -e 's/&gt;/>/g;s/&lt;/</g;s/&amp;/\&/g;s/&quot;/"/g;s/&#39;/'"'"'/g' | grep -v '^\s*$' | cut -c1-300; }
show() { echo "### $1"; cat "$1"; echo; }
show samples/BackgroundTimer/source/BackgroundTimerApp.mc
show samples/BackgroundTimer/source/BackgroundTimerBackground.mc
show samples/BackgroundTimer/manifest.xml
show samples/WebRequest/source/WebRequestDelegate.mc
show samples/WebRequest/monkey.jungle
ls -R samples/ConfigurableWatchFace | head -60
for f in $(find samples/ConfigurableWatchFace -name '*.xml' | grep -iE 'settings|propert' | head -4); do show $f; done
ls samples/Menu2Sample/source; sed -n '1,80p' samples/Menu2Sample/source/Menu2SampleMenuDelegate.mc 2>/dev/null
echo "### Test doc"; strip < doc/Toybox/Test.html | sed -n '1,140p'
echo "### GlanceView"; strip < doc/Toybox/WatchUi/GlanceView.html | sed -n '8,60p'
echo "### AppBase"; strip < doc/Toybox/Application/AppBase.html | grep -nE 'getGlanceView|getServiceDelegate|onBackgroundData|onSettingsChanged|getInitialView|Returns|API Level|Glance|Poly' | head -60
echo "### makeWebRequest"; strip < doc/Toybox/Communications.html | awk '/makeWebRequest\(url/{c++} c>=2' | sed -n '1,120p'
echo "### Background"; strip < doc/Toybox/Background.html | grep -nE 'exit|registerForTemporalEvent|deleteTemporalEvent|minute|size|limit|memory|second' | head -40
echo "### TextArea"; strip < doc/Toybox/WatchUi/TextArea.html | sed -n '8,70p'
echo "### docs dir"; ls doc/docs | head; ls /connectiq/*.html
echo "### resources.xsd"; grep -nE 'name="(type|settingType|configType)"|enumeration' bin/resources.xsd | head -80
