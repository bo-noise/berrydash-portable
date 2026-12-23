#!/bin/bash
# Berry Dash - PortMaster launcher (v4, con runtime pygame-ce opcional)

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source "$controlfolder/control.txt"
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

# Ports de 32 bits: descomenta si tu build es de 32 bits
# export PORT_32BIT="Y"

GAMEDIR="/$directory/ports/berrydash"
cd "$GAMEDIR" || exit 1

export PYGAME_HIDE_SUPPORT_PROMPT=1
# main.py escribe log.txt; aquí solo se captura stderr
> "$GAMEDIR/berrydash/log.txt"
exec 2>>"$GAMEDIR/berrydash/log.txt"
$ESUDO chmod 666 /dev/tty1
$ESUDO chmod 666 /dev/uinput 2>/dev/null

# Runtime pygame-ce (https://github.com/viniciusfs/pygame-ce-runtime), opcional.
# Si existe el .squashfs en esta carpeta lo montamos; si no, usamos el python3 del sistema.
PY="python3"
MOUNTED=""
# Prueba cada variante (xz, gzip...) hasta que una monte; el error de mount queda en log.txt
for RUNTIME_IMG in "$GAMEDIR"/pygame-ce_*.squashfs; do
  [ -f "$RUNTIME_IMG" ] || continue
  $ESUDO mkdir -p /runtime
  if $ESUDO mount -t squashfs -o loop,ro "$RUNTIME_IMG" /runtime 2>>"$GAMEDIR/log.txt"; then
    MOUNTED="$RUNTIME_IMG"
    break
  fi
  echo "[launcher] fallo al montar $(basename "$RUNTIME_IMG"), pruebo otra variante" >> "$GAMEDIR/log.txt"
done

if [ -n "$MOUNTED" ] && [ -x /runtime/bin/python ]; then
  export PYTHONHOME=/runtime
  export PYTHONPATH=/runtime/lib/python3.12
  PY="/runtime/bin/python"
  echo "[launcher] runtime montado: $(basename "$MOUNTED")" >> "$GAMEDIR/log.txt"
else
  echo "[launcher] sin runtime montado, uso python3 del sistema" >> "$GAMEDIR/log.txt"
fi

$GPTOKEYB "$PY" -c "$GAMEDIR/game.gptk" &
pm_platform_helper "$PY"
"$PY" berrydash/main.py
$ESUDO umount /runtime 2>/dev/null
pm_finish
