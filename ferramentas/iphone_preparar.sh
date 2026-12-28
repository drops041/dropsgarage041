#!/bin/bash
# (28/12) Parte do Linux da montagem do iPhone (roda no GitHub, ver .github/workflows/iphone.yml): baixa o Godot, deixa o jogo
# leve (celular.py), importa e exporta o projeto do Xcode. Uso: iphone_preparar.sh PASTA_DE_SAIDA   (mexe na pasta do projeto!)
set -o pipefail
SAIDA="$1"; R="$PWD"; T="${RUNNER_TEMP:-/tmp}/godot48"; LOG="$T/log.txt"
mkdir -p "$SAIDA/ios" "$T"
falhou() {   # o fim do log vira aviso na página da montagem
	echo "::error title=$1::$(tail -c 3000 "$LOG" | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}')"
	exit 1
}
echo "== Godot"
B="https://github.com/godotengine/godot-builds/releases/download/$VERSAO"
{ curl -fsSL -o "$T/g.zip" "$B/Godot_v${VERSAO}_linux.x86_64.zip" && unzip -qo "$T/g.zip" -d "$T" &&
	curl -fsSL -o "$T/t.tpz" "$B/Godot_v${VERSAO}_export_templates.tpz" &&
	mkdir -p "$HOME/.local/share/godot/export_templates/${VERSAO/-/.}" &&
	unzip -qoj "$T/t.tpz" templates/ios.zip templates/version.txt -d "$HOME/.local/share/godot/export_templates/${VERSAO/-/.}"; } > "$LOG" 2>&1 || falhou "baixar o Godot"
rm -f "$T/t.tpz" "$T/g.zip"
G="$T/Godot_v${VERSAO}_linux.x86_64"; chmod +x "$G"
echo "== jogo mais leve"
pip install -q numpy zstandard > "$LOG" 2>&1 || falhou "pip"
pip install -q meshoptimizer==0.2.30a0 || echo "::warning::sem meshoptimizer, os modelos ficam com o peso do PC"
python3 ferramentas/celular.py "$R" > "$LOG" 2>&1 || falhou "celular.py"
tail -3 "$LOG"
echo "== importar"
timeout 3000 "$G" --headless --path "$R" --import > "$LOG" 2>&1; echo "saiu $?"
timeout 1500 "$G" --headless --path "$R" --import > "$LOG" 2>&1; echo "saiu $?"
[ "$(ls "$R/.godot/imported" 2>/dev/null | wc -l)" -gt 1500 ] || falhou "importar"
python3 ferramentas/celular.py "$R" --apertar > "$LOG" 2>&1 || falhou "apertar"
cat "$LOG"
echo "== exportar"
timeout 1500 "$G" --headless --path "$R" --export-release "iPhone" "$SAIDA/ios/DropsGarageRacha.ipa" > "$LOG" 2>&1; echo "saiu $?"
P="$SAIDA/ios/DropsGarageRacha.pck"
[ -d "$SAIDA/ios/DropsGarageRacha.xcodeproj" ] && [ "$(stat -c %s "$P" 2>/dev/null || echo 0)" -gt 300000000 ] || falhou "exportar"
ls -la "$SAIDA/ios"
tar -cf "$SAIDA/xcode.tar" -C "$SAIDA" ios && ls -la "$SAIDA/xcode.tar"
