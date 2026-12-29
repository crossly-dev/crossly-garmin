#!/bin/bash
cd /connectiq
strip() { sed -e 's/<[^>]*>//g' -e 's/&gt;/>/g;s/&lt;/</g;s/&amp;/\&/g;s/&quot;/"/g;s/&#39;/'"'"'/g' | grep -v '^\s*$' | cut -c1-260; }
echo "### xsd"; sed -n '1,60p' bin/resources.xsd
grep -nE 'scope|maxLength|settingConfig|errorMessage|prompt|text-area|percent' bin/resources.xsd | head -50
echo "### docs tree"; find doc/docs -maxdepth 2 | head -80
echo "### scope usage"; grep -rhoE '.{120}scope=.{120}' doc/docs samples 2>/dev/null | strip | head -12
echo "### annotations in docs"; grep -rhoE '\(:[a-zA-Z]+(, ?:[a-zA-Z]+)+\)|\(:[a-zA-Z]+ :[a-zA-Z]+\)|\(:typecheck\([^)]*\)\)' doc/docs samples | sort | uniq -c | head -20
echo "### glance doc"; f=$(find doc/docs -iname '*glance*' | head -1); echo $f; [ -n "$f" ] && strip < "$f" | sed -n '1,120p'
echo "### Menu2 delegate"; cat samples/Menu2Sample/source/Menu2SampleMenuDelegate.mc 2>/dev/null | grep -v '^\s*//' | head -90; ls samples/Menu2Sample/source
echo "### String methods"; strip < doc/Toybox/Lang/String.html | grep -E '^\s+[a-zA-Z]+\(.*\)\s+as ' | head -30
echo "### Math round"; strip < doc/Toybox/Math.html | grep -E '^\s+(round|floor|ceil)\(' | head
echo "### Storage"; strip < doc/Toybox/Application/Storage.html | sed -n '8,40p'
echo "### MenuItem"; strip < doc/Toybox/WatchUi/MenuItem.html | grep -E 'initialize\(|getId|setLabel|setSubLabel' | head; strip < doc/Toybox/WatchUi/Menu2.html | grep -E 'initialize\(|addItem|setTitle' | head
echo "### Gregorian"; strip < doc/Toybox/Time/Gregorian.html | grep -E '^\s+(info|utcInfo|moment)\(' | head
echo "### fonts"; strip < doc/Toybox/Graphics.html | grep -E 'FONT_[A-Z_]+$' | tr -d ' ' | tr '\n' ' '
echo; echo "### jungle doc"; f=$(find doc/docs -iname '*jungle*' | head -1); [ -n "$f" ] && strip < "$f" | grep -nE 'excludeAnnotations|resourcePath|sourcePath|launcher|typecheck' | head -30
echo "### unit test doc"; f=$(find doc/docs -iname '*unit*' | head -1); [ -n "$f" ] && strip < "$f" | sed -n '1,200p' | grep -vE '^\s*$' | head -120
