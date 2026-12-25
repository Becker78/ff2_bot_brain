#!/bin/sh
set -eu
compiler=$(realpath "${1:?Use sh compilar.sh /caminho/para/scripting/spcomp64}")
cd "$(dirname "$0")"
"$compiler" -E "-i$(dirname "$compiler")/include" -iinclude ../tf/addons/sourcemod/scripting/ff2_bot_brain.sp -off2_bot_brain.smx
