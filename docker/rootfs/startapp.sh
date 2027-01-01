#!/bin/sh
# Wine's HTTP server ignores requests whose Host header has no port, which is
# what the Arq window sends. So the agent moves to 49052, and hostfix.exe takes
# 49050, adds the port and forwards. It must be a Windows program: the agent only
# accepts callers that are administrator processes.
export HOME=/config WINEPREFIX=/config/wine WINEDEBUG=-all
C="$WINEPREFIX/drive_c/ProgramData/ArqAgent/arqagentconfig.json"

die() {
    echo "setup failed: $*. It starts over on the next try." >&2
    wineserver -k
    sleep 60
    exit 1
}

if [ ! -f "$WINEPREFIX/.ready" ]; then
    echo "first start: installing .NET 4.8 and Arq, about 10 minutes; the screen stays blank"
    wineserver -k
    rm -rf "$WINEPREFIX"
    # no wine-mono prompt: real .NET goes in instead
    WINEARCH=win64 WINEDLLOVERRIDES=mscoree= wineboot -i || die "could not create the Wine prefix"
    wineserver -w
    # Gecko, so Wine never asks to download it
    for m in /opt/wine-stable/share/wine/gecko/*.msi; do
        wine msiexec /i "Z:$(echo "$m" | tr / '\\')" /qn || die "Gecko did not install"
    done
    wineserver -w
    echo "first start: .NET 4.8 (from Microsoft)"
    winetricks -q -f dotnet48 || die ".NET 4.8 did not install"
    winecfg -v win11
    # No system tray here, so Wine would draw it as a stray box.
    wine reg add 'HKCU\Software\Wine\Explorer' /v ShowSystray /t REG_DWORD /d 0 /f
    wineserver -w
    rm -rf /config/.cache/winetricks
    echo "first start: Arq (from arqbackup.com)"
    curl -fsSL https://www.arqbackup.com/download/arqbackup/Arq7.msi -o /tmp/Arq7.msi || die "could not download Arq"
    wine msiexec /i 'Z:\tmp\Arq7.msi' /qn || die "Arq did not install"
    rm -f /tmp/Arq7.msi
    i=0
    until [ -f "$C" ] || [ $i -ge 120 ]; do sleep 2; i=$((i + 2)); done
    [ -f "$C" ] || die "the Arq agent wrote no configuration"
    sleep 10
    wine net stop Arq7Agent
    sed -i 's/"agentRequestPort":[0-9]*/"agentRequestPort":49052/' "$C"
    wine 'C:\windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe' /nologo /out:'C:\hostfix.exe' 'Z:\defaults\hostfix.cs' || die "could not build hostfix.exe"
    wineserver -w
    touch "$WINEPREFIX/.ready"
    echo "first start: done"
fi

wineserver -p
if ! pgrep -f 'hostfix\.exe' >/dev/null; then
    wine 'C:\hostfix.exe' >/config/hostfix.log 2>&1 &
fi
wine net start Arq7Agent
sleep 20
# Arq ignores a saved window position that is off screen, and under Wine a window
# near the top is saved with a negative one.
sed -i -E 's/<value>(-[0-9]+|0),(-?[0-9]+,[0-9]+,[0-9]+)</<value>1,\2</; s/<value>([0-9]+),(-[0-9]+|0),([0-9]+,[0-9]+)</<value>\1,1,\3</' \
    "$WINEPREFIX"/drive_c/users/*/AppData/Local/Arq/*/*/user.config 2>/dev/null
exec wine 'C:\Program Files (x86)\Arq 7\ArqExe\Arq.exe'
