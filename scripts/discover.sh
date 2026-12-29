#!/bin/bash
cd /connectiq
echo "### samples"; ls samples
echo "### doc"; ls doc | head -30; ls doc/Toybox 2>/dev/null | head -80
echo "### annotations"; grep -rhoE '^\s*\(:[a-zA-Z_, :]+\)' samples --include=*.mc | sed 's/^\s*//' | sort | uniq -c | sort -rn | head -30
echo "### files with glance"; grep -rlE 'GlanceView|getGlanceView|ServiceDelegate|Test\.|:test' samples --include=*.mc | head -40
echo "### manifests"; for s in samples/*/manifest.xml; do grep -hE 'iq:application' $s | head -1 | cut -c1-260; done | sort | uniq -c | sort -rn | head -12
strip() { sed -e 's/<[^>]*>//g' -e 's/&gt;/>/g;s/&lt;/</g;s/&amp;/\&/g;s/&quot;/"/g;s/&#39;/'"'"'/g' | grep -v '^\s*$'; }
echo "### Communications doc"; f=$(ls doc/Toybox/Communications.html 2>/dev/null); [ -n "$f" ] && strip < $f | sed -n '1,400p' | cut -c1-400
