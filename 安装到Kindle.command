#!/bin/bash
set -eu
set -o pipefail
cd "$(dirname "$0")"
bundle=$PWD
fail() { echo "安装停止：$*" >&2; exit 1; }
volumes=()
for disk in /Volumes/*; do
    if [[ -d "$disk/documents" && ( -d "$disk/system" || -d "$disk/extensions" ) ]]; then
        volumes+=("$disk")
    fi
done
[[ ${#volumes[@]} == 1 ]] || fail "请让一台 Kindle 通过 USB 进入磁盘模式，然后重新运行。检测到 ${#volumes[@]} 个候选磁盘。"
volume=${volumes[0]}
echo "安装位置：$volume"
[[ -w "$volume" ]] || fail "Kindle 磁盘不可写。"
plugin=koreader/plugins/kt3calendar.koplugin
entry=extensions/kt3calendar
[[ -f "$bundle/$plugin/main.lua" && -f "$bundle/$entry/start.sh" ]] || fail "请先完整解压台历包。"
tempdir=$(mktemp -d)
stagedir=""
cleanup() {
    rm -rf "$tempdir"
    if [[ -n "$stagedir" ]]; then rm -rf "$stagedir"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
# Reserve space for each new directory on the destination before publishing it.
stage_copy() { mkdir -p "$(dirname "$stagedir/$1")"; cp -R "$2" "$stagedir/$1"; }
publish() {
    local path=$1
    [[ ! -e "$volume/$path" ]] || fail "$path 已存在，请重新运行以检查。"
    mkdir -p "$(dirname "$volume/$path")"
    mv "$stagedir/$path" "$volume/$path"
}
upgrade_main=false
for path in "$entry" "$plugin"; do
    if [[ -e "$volume/$path" ]]; then
        if [[ "$path" == "$plugin" && -f "$volume/$plugin/main.lua" ]]; then
            installed_hash=$(/usr/bin/shasum -a 256 "$volume/$plugin/main.lua" | cut -d ' ' -f 1)
            if [[ "$installed_hash" == "01a86685abdc05d0383339a8a53742d2e044ad9551107ce3fc2c89801aff1c2d" || "$installed_hash" == "ed7761565285133c0e56247984e561d3102526b0caa7cc86ce5fb361243e4ada" || "$installed_hash" == "0d6bd65d796b6635428b27c165cecb51789618534f5624881fca91d9eb747009" || "$installed_hash" == "e753236b37a6aecea6852bbf4de4f5e95babd3b97f4874788723e4944d331dc4" || "$installed_hash" == "68f7460afdedf98b14110d79cbabfb651130ffcfd9ff3b650a1569d36cf3dcda" || "$installed_hash" == "7fdc38d5a1ebea0f515478ea40f75ea61e564518233f9b3454be353a8bca60bf" || "$installed_hash" == "658b1b6aa07c77c10ca4257e4f63efc161539aa1b380ce2acb519c7d811f1f45" ]]; then
                quote_hash=$(/usr/bin/shasum -a 256 "$volume/$plugin/quotes.lua" | cut -d ' ' -f 1)
                [[ "$quote_hash" == "9a3a3a3caa98113dd6038ca2e49ad21cb2fa2bedadd012199bddb8e6789210ec" ]] || cmp -s "$volume/$plugin/quotes.lua" "$bundle/$plugin/quotes.lua" || fail "设备上的语录库有自定义修改，请先备份。"
                diff -qr -x 'quotes.lua' -x 'main.lua' -x '._*' -x '.DS_Store' "$bundle/$plugin" "$volume/$plugin" >/dev/null || fail "原台历目录有其他修改，请先备份。"
                upgrade_main=true
                continue
            fi
        fi
        diff -qr -x '._*' -x '.DS_Store' "$bundle/$path" "$volume/$path" >/dev/null || fail "设备上的 $path 与安装包不同。请先将该目录移到 Mac 备份，再重新运行。"
    fi
done
stagedir=$(mktemp -d "$volume/.kt3-calendar.XXXXXX")
export COPYFILE_DISABLE=1
if [[ ! -f "$volume/koreader/koreader.sh" ]]; then
    [[ ! -e "$volume/koreader" ]] || fail "检测到不完整的 koreader 目录。请先将它移到 Mac 备份。"
    echo "正在 Mac 上获取 KT3 运行环境（kindlepw2）……"
    /usr/bin/curl -fsSL --connect-timeout 8 --max-time 30 --retry 1 'https://api.github.com/repos/koreader/koreader/releases/latest' -o "$tempdir/release.json" || fail "无法取得官方版本资料。请检查 Mac 的网络后重试。"
    /usr/bin/perl -MJSON::PP -0777 -ne '
        my $r = decode_json($_);
        my @a = grep { $_->{name} =~ /^koreader-kindlepw2-[\w.-]+\.zip$/ } @{$r->{assets}};
        die "未找到唯一的 kindlepw2 安装包\n" unless @a == 1;
        my $a = $a[0];
        die "下载地址异常\n" unless $a->{browser_download_url} =~ m{^https://github\.com/koreader/koreader/releases/download/[\w.-]+/[\w.-]+$};
        die "官方版本缺少 SHA-256 校验值，请按说明手动安装 KOReader。\n" unless ($a->{digest} // "") =~ /^sha256:([a-f0-9]{64})$/;
        my $digest = $1;
        die "发布附件编号异常\n" unless defined $a->{id} && $a->{id} =~ /^\d+$/;
        print "$a->{browser_download_url}\n$digest\n$a->{id}\n";
    ' "$tempdir/release.json" > "$tempdir/asset"
    url=$(sed -n '1p' "$tempdir/asset")
    expected=$(sed -n '2p' "$tempdir/asset")
    asset_id=$(sed -n '3p' "$tempdir/asset")
    release_path=${url#https://github.com/koreader/koreader/releases/download/}
    name=${url##*/}
    valid_zip() {
        [[ -f "$1" ]] && [[ "$(/usr/bin/shasum -a 256 "$1" | cut -d ' ' -f 1)" == "$expected" ]]
    }
    runtime="$tempdir/runtime.zip"
    for local_zip in "$bundle/$name" "$HOME/Downloads/$name"; do
        if valid_zip "$local_zip"; then runtime=$local_zip; break; fi
    done
    if ! valid_zip "$runtime"; then
        sources=("https://api.github.com/repos/koreader/koreader/releases/assets/$asset_id" "$url" "https://downloads.sourceforge.net/project/koreader.mirror/$release_path")
        labels=("GitHub 附件接口" "GitHub 发布页" "SourceForge 镜像")
        for i in 0 1 2; do
            echo "正在尝试 ${labels[$i]}……"
            if /usr/bin/curl -fL --connect-timeout 8 --speed-time 20 --speed-limit 1024 --max-time 240 -H 'Accept: application/octet-stream' "${sources[$i]}" -o "$runtime" && valid_zip "$runtime"; then
                break
            fi
        done
        valid_zip "$runtime" || fail "三个下载入口均未取得通过校验的 $name。可用浏览器下载同名 ZIP 到 Mac 的下载目录，再运行本安装程序。"
    fi
    /usr/bin/unzip -q "$runtime" -d "$tempdir/runtime"
    [[ -f "$tempdir/runtime/koreader/koreader.sh" ]] || fail "KOReader 压缩包的目录结构发生了变化。"
    stage_copy koreader "$tempdir/runtime/koreader"
    [[ ! -e "$stagedir/$plugin" ]] || fail "KOReader 包含同名插件。"
    stage_copy "$plugin" "$bundle/$plugin"
    if [[ -d "$tempdir/runtime/extensions/koreader" && ! -e "$volume/extensions/koreader" ]]; then
        stage_copy extensions/koreader "$tempdir/runtime/extensions/koreader"
        publish extensions/koreader
    fi
    publish koreader
elif [[ "$upgrade_main" == true ]]; then
    cp "$bundle/$plugin/main.lua" "$stagedir/main.lua"
    cmp -s "$bundle/$plugin/main.lua" "$stagedir/main.lua" || fail "插件更新文件校验失败。"
    cp "$bundle/$plugin/quotes.lua" "$stagedir/quotes.lua"
    cmp -s "$bundle/$plugin/quotes.lua" "$stagedir/quotes.lua" || fail "语录库校验失败。"
    mv -f "$stagedir/quotes.lua" "$volume/$plugin/quotes.lua"
    mv -f "$stagedir/main.lua" "$volume/$plugin/main.lua"
elif [[ ! -e "$volume/$plugin" ]]; then
    stage_copy "$plugin" "$bundle/$plugin"
    publish "$plugin"
fi
if [[ ! -e "$volume/$entry" ]]; then
    stage_copy "$entry" "$bundle/$entry"
    publish "$entry"
fi
diff -qr -x '._*' -x '.DS_Store' "$bundle/$plugin" "$volume/$plugin" >/dev/null
diff -qr -x '._*' -x '.DS_Store' "$bundle/$entry" "$volume/$entry" >/dev/null
echo "台历安装完成。请在访达安全弹出 Kindle，然后打开 KUAL → 桌面台历。"
