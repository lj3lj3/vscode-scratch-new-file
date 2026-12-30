#!/bin/zsh
# 把当前源码打包成 VSIX 并安装到 VSCode，安装目录由 CLI 自行管理
set -e

SRC="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
VSIX="$SRC/local.scratch-new-file-0.0.1.vsix"
CODE_CLI="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"

node --check "$SRC/extension.js"

mkdir -p "$WORK/extension"
cp "$SRC/extension.js" "$SRC/package.json" "$SRC/README.md" "$WORK/extension/"

cat > "$WORK/[Content_Types].xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension=".json" ContentType="application/json"/><Default Extension=".vsixmanifest" ContentType="text/xml"/><Default Extension=".md" ContentType="text/markdown"/><Default Extension=".js" ContentType="application/javascript"/><Default Extension=".txt" ContentType="text/plain"/></Types>
EOF

# VSIX manifest 的描述统一取自 package.json，避免两处文案不一致
DESC="$(python3 -c 'import json,sys,xml.sax.saxutils as x; print(x.escape(json.load(open(sys.argv[1]))["description"]))' "$SRC/package.json")"

cat > "$WORK/extension.vsixmanifest" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011" xmlns:d="http://schemas.microsoft.com/developer/vsx-schema-design/2011">
  <Metadata>
    <Identity Language="en-US" Id="scratch-new-file" Version="0.0.1" Publisher="local" />
    <DisplayName>Scratch New File</DisplayName>
    <Description xml:space="preserve">$DESC</Description>
    <Tags></Tags>
    <Categories>Other</Categories>
    <GalleryFlags>Public</GalleryFlags>
    <Properties>
      <Property Id="Microsoft.VisualStudio.Code.Engine" Value="^1.90.0" />
      <Property Id="Microsoft.VisualStudio.Code.ExtensionKind" Value="workspace" />
      <Property Id="Microsoft.VisualStudio.Services.Content.Pricing" Value="Free"/>
    </Properties>
  </Metadata>
  <Installation><InstallationTarget Id="Microsoft.VisualStudio.Code"/></Installation>
  <Dependencies/>
  <Assets>
    <Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true" />
    <Asset Type="Microsoft.VisualStudio.Services.Content.Details" Path="extension/README.md" Addressable="true" />
  </Assets>
</PackageManifest>
EOF

(cd "$WORK" && zip -q -r -X "$VSIX" '[Content_Types].xml' extension.vsixmanifest extension)
rm -rf "$WORK"

"$CODE_CLI" --install-extension "$VSIX" --force
echo "源码目录: $SRC"
echo "VSIX: $VSIX"
