#!/bin/bash
# (28/12) Parte do Mac da montagem do iPhone: compila o projeto do Xcode sem assinar e fecha o IPA. Uso: iphone_compilar.sh PASTA
cd "$1" || exit 1
tar -xf xcode.tar && rm xcode.tar && cd ios || exit 1
xcodebuild -version
xcodebuild -project DropsGarageRacha.xcodeproj -list
xcodebuild -project DropsGarageRacha.xcodeproj -scheme DropsGarageRacha -configuration Release -sdk iphoneos \
	-destination "generic/platform=iOS" SYMROOT="$PWD/saida" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
	COMPILER_INDEX_STORE_ENABLE=NO build > ../xcode.txt 2>&1
if [ $? != 0 ]; then
	echo "::error title=xcodebuild::$( { grep -E "error:|Undefined|ld: " ../xcode.txt | sort -u | head -25; tail -25 ../xcode.txt; } | cut -c1-400 | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}')"
	exit 1
fi
APP=$(find saida -maxdepth 3 -name "*.app" -type d | head -1)
[ -f "$APP/DropsGarageRacha" ] && [ -f "$APP/DropsGarageRacha.pck" ] || { echo "::error title=app incompleto::$(ls "$APP" | tr '\n' ' ')"; exit 1; }
du -sh "$APP"; ls "$APP" | head -40; file "$APP/DropsGarageRacha"; plutil -p "$APP/Info.plist" | head -60
mkdir Payload && cp -R "$APP" Payload/ && zip -qry ../DropsGarageRacha.ipa Payload && ls -la ../DropsGarageRacha.ipa
