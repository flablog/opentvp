#!/bin/sh
# SPDX-License-Identifier: CC0-1.0
# Signs build/opentvp-macos with a Developer ID certificate and has Apple notarize it (after ./build.sh all).
# Runs on macOS (codesign, notarytool). Reads its secrets from the environment:
#   MACOS_CERT_P12        base64 of the Developer ID Application certificate + private key (.p12)
#   MACOS_CERT_PASSWORD   the .p12's password
#   ASC_KEY_P8            base64 of the App Store Connect API key (.p8, team key, Developer role)
#   ASC_KEY_ID            its Key ID
#   ASC_ISSUER_ID         its Issuer ID
# The certificate goes into a temporary keychain, removed at the end with the key files.
set -e
cd "$(dirname "$0")"
BIN=build/opentvp-macos
for v in MACOS_CERT_P12 MACOS_CERT_PASSWORD ASC_KEY_P8 ASC_KEY_ID ASC_ISSUER_ID; do
    eval "[ -n \"\${$v}\" ]" || { echo "sign_macos.sh: $v is not set" >&2; exit 1; }
done
TMP=$(mktemp -d)
KC=$TMP/sign.keychain-db
KC_PW=$(uuidgen)
OLD_KCS=$(security list-keychains -d user | tr -d '"')
cleanup() {
    security list-keychains -d user -s $OLD_KCS
    security delete-keychain "$KC" 2>/dev/null || true
    rm -rf "$TMP"
}
trap cleanup EXIT

# certificate -> temporary keychain that codesign can use without a prompt
printf %s "$MACOS_CERT_P12" | base64 --decode > "$TMP/cert.p12"
security create-keychain -p "$KC_PW" "$KC"
security set-keychain-settings -lut 3600 "$KC"
security unlock-keychain -p "$KC_PW" "$KC"
security import "$TMP/cert.p12" -k "$KC" -P "$MACOS_CERT_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple: -s -k "$KC_PW" "$KC" > /dev/null
security list-keychains -d user -s "$KC" $OLD_KCS

# hardened runtime + secure timestamp: both required by notarization
codesign --force --options runtime --timestamp --keychain "$KC" -s "Developer ID Application" "$BIN"
codesign --verify --strict --verbose=2 "$BIN"

# notarization: a bare binary cannot be stapled, Gatekeeper checks it online on first run
printf %s "$ASC_KEY_P8" | base64 --decode > "$TMP/key.p8"
ditto -c -k "$BIN" "$TMP/notarize.zip"
xcrun notarytool submit "$TMP/notarize.zip" --key "$TMP/key.p8" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID" \
    --wait --output-format json > "$TMP/result.json"
cat "$TMP/result.json"; echo
STATUS=$(plutil -extract status raw "$TMP/result.json")
if [ "$STATUS" != Accepted ]; then
    ID=$(plutil -extract id raw "$TMP/result.json")
    xcrun notarytool log "$ID" --key "$TMP/key.p8" --key-id "$ASC_KEY_ID" --issuer "$ASC_ISSUER_ID" || true
    echo "sign_macos.sh: notarization $STATUS" >&2
    exit 1
fi
echo "sign_macos.sh: $BIN signed and notarized"
