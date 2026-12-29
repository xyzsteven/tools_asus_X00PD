#!/bin/bash
# Check that the built apps are signed with our keys and not with the public AOSP test keys: debug/check-keys.sh
# CtsShimPrebuilt is an empty Google test app that comes signed and has no special rights.
cd "$(dirname "$0")/../nusantara-10" || exit 1; P=out/target/product/X00P; D=build/make/target/product/security; N=vendor/asus/X00P-keys
sig(){ openssl x509 -in $1 -outform DER | sha256sum | cut -c1-64; }
export J="prebuilts/jdk/jdk9/linux-x86/bin/java -jar prebuilts/sdk/tools/linux/lib/apksigner.jar verify --min-sdk-version 29 --print-certs"
L=$(find $P/system $P/vendor -name '*.apk' ! -name CtsShimPrebuilt.apk | xargs -P8 -I{} sh -c 'd=$($J "{}" 2>/dev/null | grep -m1 "SHA-256 digest" | grep -oE "[0-9a-f]{64}"); echo "${d:-unreadable} {}"')
bad=0; for k in testkey platform shared media networkstack; do n=$(grep -c "^$(sig $D/$k.x509.pem)" <<< "$L"); [ $n = 0 ] || { echo "test key $k: $n apps"; bad=1; }; [ $k = testkey ] && m=releasekey || m=$k; echo "our key $m: $(grep -c "^$(sig $N/$m.x509.pem)" <<< "$L") apps"; done
echo "unreadable: $(grep '^unreadable' <<< "$L" | sed 's#.*/##' | tr '\n' ' ')"; [ "$(grep -c "^$(sig $N/platform.x509.pem)" <<< "$L")" -gt 100 ] || bad=1; exit $bad
