#!/bin/bash
ls /connectiq /connectiq/bin
cat /connectiq/bin/version.txt 2>/dev/null
monkeyc --help 2>&1 | head -80
monkeydo 2>&1 | head -20
which node python3 convert xdotool import xwd scrot 2>&1
ls /root/.Garmin/ConnectIQ/Devices | wc -l
ls /root/.Garmin/ConnectIQ/Devices/fenix7
head -c 1500 /root/.Garmin/ConnectIQ/Devices/fenix7/compiler.json
echo
cd /root/.Garmin/ConnectIQ/Devices
for d in *; do
  f=$d/compiler.json
  tr -d '\n ' < $f | awk -v d="$d" '{
    wa="";gl="";bg="";wi="";
    s=$0;
    while (match(s,/\{[^{}]*"type":"[A-Za-z]+"[^{}]*\}/)) { e=substr(s,RSTART,RLENGTH); s=substr(s,RSTART+RLENGTH);
      t=e; sub(/.*"type":"/,"",t); sub(/".*/,"",t); m=e; if (m ~ /"memoryLimit":/) { sub(/.*"memoryLimit":/,"",m); sub(/[^0-9].*/,"",m);} else m="?";
      if(t=="watchApp")wa=m; if(t=="glance")gl=m; if(t=="background")bg=m; if(t=="widget")wi=m; }
    fam=$0; sub(/.*"deviceFamily":"/,"",fam); sub(/".*/,"",fam);
    li=$0; if (li ~ /"launcherIcon":\{/) { sub(/.*"launcherIcon":\{/,"",li); sub(/\}.*/,"",li);} else li="?";
    v="";s=$0; while (match(s,/"connectIQVersion":"[0-9.]+"/)) { x=substr(s,RSTART+20,RLENGTH-21); if (x>v) v=x; s=substr(s,RSTART+RLENGTH);} 
    print d"|"fam"|app="wa"|widget="wi"|glance="gl"|bg="bg"|icon="li"|ciq="v }'
done
