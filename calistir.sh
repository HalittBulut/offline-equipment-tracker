#!/usr/bin/env sh
# Kullanım: ./calistir.sh baslangic.json komutlar.jsonl > sonuclar.jsonl
DIZIN="$(cd "$(dirname "$0")" && pwd)"
DART="$(command -v dart)" || { echo "dart bulunamadı. Flutter veya Dart SDK kurun." >&2; exit 1; }
# Flutter'ın dart betiği açılışta kilit bekleyebilir, varsa altındaki dart doğrudan kullanılır.
for ADAY in "$(dirname "$DART")/cache/dart-sdk/bin/dart" "$(dirname "$DART")/cache/dart-sdk/bin/dart.exe"; do
    [ -x "$ADAY" ] && DART="$ADAY" && break
done
exec "$DART" "$DIZIN/modul/bin/calistir.dart" "$@"
