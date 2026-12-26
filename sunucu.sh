#!/usr/bin/env sh
# Kullanım: ./sunucu.sh [baslangic.json] [port]
DIZIN="$(cd "$(dirname "$0")" && pwd)"
exec dart "$DIZIN/sunucu/sunucu.dart" "${1:-$DIZIN/ornek/baslangic.json}" "${2:-8080}"
