#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SOURCE_APP="$SCRIPT_DIR/EasySplit.app"
APP_PATH="/Applications/EasySplit.app"
BUNDLE_ID="com.hanfeilab.easysplit"
CERT_NAME="EasySplit Local Code Signing"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"

fail() {
  echo ""
  echo "安装失败：$1"
  read -r -p "按回车键退出..."
  exit 1
}

[ -d "$SOURCE_APP" ] || fail "安装包中没有找到 EasySplit.app。"
[ -f "$SCRIPT_DIR/easysplit" ] || fail "安装包中没有找到 easysplit 命令。"
command -v openssl >/dev/null 2>&1 || fail "系统没有找到 openssl。"
[ -f "$KEYCHAIN" ] || fail "没有找到登录钥匙串。"

echo "正在停止旧版 EasySplit（如果正在运行）……"
pkill -x EasySplit 2>/dev/null || true
pkill -x EasySplitEdge 2>/dev/null || true
sleep 1

echo "正在安装后台程序……"
sudo rm -rf "$APP_PATH"
sudo ditto "$SOURCE_APP" "$APP_PATH"

echo "正在检查 EasySplit 的本机签名证书……"
if security find-identity -v -p codesigning "$KEYCHAIN" 2>/dev/null | grep -Fq "$CERT_NAME"; then
  SIGN_IDENTITY="$CERT_NAME"
  echo "已找到之前创建的证书，将继续使用同一身份。"
else
  echo "首次设置：正在为这台 Mac 创建专用签名证书……"
  WORK_DIR="$(mktemp -d)"
  trap 'rm -rf "$WORK_DIR"' EXIT
  cat > "$WORK_DIR/cert.cnf" <<EOF
[req]
prompt = no
distinguished_name = subject
x509_extensions = code_signing
[subject]
CN = $CERT_NAME
[code_signing]
basicConstraints = critical,CA:TRUE
keyUsage = critical,digitalSignature,keyCertSign,cRLSign
extendedKeyUsage = critical,codeSigning
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid,issuer
EOF
  openssl req -new -newkey rsa:2048 -x509 -nodes -days 3650 \
    -config "$WORK_DIR/cert.cnf" \
    -keyout "$WORK_DIR/private.key" -out "$WORK_DIR/certificate.pem" \
    || fail "创建签名证书失败。"
  P12_PASSWORD="$(openssl rand -hex 24)"
  openssl pkcs12 -export -inkey "$WORK_DIR/private.key" \
    -in "$WORK_DIR/certificate.pem" -out "$WORK_DIR/identity.p12" \
    -passout "pass:$P12_PASSWORD" \
    || fail "导出签名证书失败。"
  security import "$WORK_DIR/identity.p12" -k "$KEYCHAIN" \
    -P "$P12_PASSWORD" -T /usr/bin/codesign -T /usr/bin/security \
    || fail "导入签名证书失败。"
  security add-trusted-cert -r trustRoot -p codeSign \
    -k "$KEYCHAIN" "$WORK_DIR/certificate.pem" \
    || fail "设置本机证书信任失败。"
  SIGN_IDENTITY="$CERT_NAME"
fi

echo "正在为 EasySplit Edge 签名……"
sudo codesign --force --deep --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" "$APP_PATH" \
  || fail "应用签名失败。"
codesign --verify --strict --verbose=2 "$APP_PATH" \
  || fail "签名验证未通过。"
xattr -dr com.apple.quarantine "$APP_PATH" 2>/dev/null || true

echo "正在安装 easysplit 命令……"
sudo mkdir -p /usr/local/bin
sudo install -m 755 "$SCRIPT_DIR/easysplit" /usr/local/bin/easysplit

echo ""
echo "安装完成。"
echo "以后启动：easysplit"
echo "停止运行：easysplit stop"
echo ""
echo "首次启动时，系统可能要求辅助功能权限。请只授权 EasySplit Edge。"
echo "安装后请不要移动 /Applications/EasySplit.app。"
read -r -p "按回车键退出……"
