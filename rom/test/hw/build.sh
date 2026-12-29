#!/bin/bash
# Compile HwTest.java to HwTest.jar with the compilers of the ROM source: test/hw/build.sh
cd "$(dirname "$0")" && P=../../nusantara-10/prebuilts || exit 1; J=$P/jdk/jdk9/linux-x86/bin; T=$(mktemp -d); trap 'rm -rf $T' EXIT
A=$P/sdk/29/system/android.jar; L=$(find $P/sdk/tools -name core-lambda-stubs.jar | head -1); D=$(find $P/r8 -name 'r8*.jar' | sort | tail -1)
$J/javac -nowarn -source 8 -target 8 -bootclasspath "$A:$L" -d $T HwTest.java && $J/java -cp "$D" com.android.tools.r8.D8 --min-api 29 --lib "$A" --output HwTest.jar $T/*.class && ls -l HwTest.jar
