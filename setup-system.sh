#!/bin/bash
#==================================================================
#  Mac標準Apache & 訓練生環境 自動セットアップスクリプト
#------------------------------------------------------------------
#  ■ このスクリプトがやること
#    1. 新規ユーザー作成時に「Sites」フォルダが自動で作られるよう、
#       ユーザーテンプレートに初期ファイルを配置します。
#    2. Apache の設定ファイル(httpd.conf)で、ユーザーごとの
#       Web公開機能(mod_userdir)を有効にします。
#    3. 公開フォルダ(/Users/*/Sites)へのアクセス許可を設定します。
#    4. Webサーバー(Apache)を起動します。
#
#  ■ 実行方法
#    ターミナルで以下のように入力してください(パスワードを聞かれます)。
#
#        sudo bash setup-system.sh
#
#  ■ 注意事項
#    ・管理者(admin)権限のあるアカウントで実行してください。
#    ・変更前の設定ファイルは、同じ場所に「.orig」という名前で
#      自動バックアップされます。
#    ・2回以上実行しても問題ないように作られています
#      (設定済みの項目は自動でスキップされます)。
#    ・このスクリプトは全体の準備(1回だけ実行)です。
#      ユーザーごとの公開設定は、別途「Web開通ツール」を
#      ユーザー追加のたびに実行してください。
#
#  ■ 元に戻したいとき
#        sudo cp /etc/apache2/httpd.conf.orig /etc/apache2/httpd.conf
#        sudo cp /etc/apache2/extra/httpd-userdir.conf.orig /etc/apache2/extra/httpd-userdir.conf
#        sudo apachectl stop
#==================================================================

#--- 対象ファイルのパス定義 ---------------------------------------
TEMPLATE_DIR="/System/Library/User Template/Non_localized"
HTTPD_CONF="/etc/apache2/httpd.conf"
USERDIR_CONF="/etc/apache2/extra/httpd-userdir.conf"

#--- エラー発生時の処理 -------------------------------------------
# 途中で失敗した場合は、その場で分かりやすく案内して中断します。
abort() {
    echo ""
    echo "××××××××××××××××××××××××××××××××××××××××××××××××××"
    echo "  エラーが発生したため、処理を中断しました。"
    echo "  原因: $1"
    echo "  お手数ですが、担当者までご連絡ください。"
    echo "××××××××××××××××××××××××××××××××××××××××××××××××××"
    exit 1
}

echo "=================================================="
echo "   Mac標準Apache & 訓練生環境 自動セットアップ"
echo "=================================================="

#--- 事前チェック -------------------------------------------------
echo ""
echo "【事前チェック】実行環境を確認しています..."

# 管理者権限(sudo)で実行されているかを確認
if [ "$(id -u)" -ne 0 ]; then
    abort "管理者権限がありません。「sudo bash setup-system.sh」と入力して実行してください。"
fi

# Mac標準のApacheが存在するかを確認
if [ ! -f "$HTTPD_CONF" ]; then
    abort "Apacheの設定ファイル($HTTPD_CONF)が見つかりません。"
fi
if [ ! -f "$USERDIR_CONF" ]; then
    abort "userdir設定ファイル($USERDIR_CONF)が見つかりません。"
fi

echo "➔ OK。セットアップを開始します。"

#==================================================================
# 1. ユーザーテンプレートへの Sites フォルダ配置
#    (今後作成されるユーザー全員に、最初からWeb公開用フォルダと
#     サンプルページが用意されるようになります)
#==================================================================
echo ""
echo "【1/3】ユーザーテンプレートの設定"

if [ ! -d "${TEMPLATE_DIR}/Sites" ]; then
    echo "➔ Sitesフォルダを作成中..."
    mkdir "${TEMPLATE_DIR}/Sites" || abort "Sitesフォルダを作成できませんでした。"
else
    echo "➔ Sitesフォルダは作成済みです。"
fi

echo "➔ 初期ページ(index.html)を配置中..."
echo '<h1>Welcome to your Web Space!</h1>' > "${TEMPLATE_DIR}/Sites/index.html" \
    || abort "index.html を配置できませんでした。"

# 所有者と権限をテンプレート内の他ファイルと揃えておく
# (ユーザー作成時にコピーされる際、所有者・権限は各ユーザー用に設定し直されます)
chown -R root:wheel "${TEMPLATE_DIR}/Sites"
chmod 755 "${TEMPLATE_DIR}/Sites"
chmod 644 "${TEMPLATE_DIR}/Sites/index.html"
echo "➔ 完了しました。"

#==================================================================
# 2. httpd.conf の書き換え
#    (ユーザーごとのWeb公開機能 mod_userdir の有効化)
#    変更前のファイルは httpd.conf.orig としてバックアップします
#==================================================================
echo ""
echo "【2/3】httpd.conf の設定"

if [ ! -f "${HTTPD_CONF}.orig" ]; then
    echo "➔ 変更前のファイルを ${HTTPD_CONF}.orig にバックアップします。"
    cp "$HTTPD_CONF" "${HTTPD_CONF}.orig" || abort "httpd.conf をバックアップできませんでした。"
else
    echo "➔ バックアップ(${HTTPD_CONF}.orig)は作成済みです。"
fi

echo "➔ ユーザーごとのWeb公開機能(mod_userdir)を有効化中..."
# 「#」でコメントアウト(無効化)されている行の「#」を外して有効にします
sed -i '' 's/#LoadModule userdir_module/LoadModule userdir_module/' "$HTTPD_CONF" \
    || abort "httpd.conf の書き換えに失敗しました。"
sed -i '' 's|#Include /private/etc/apache2/extra/httpd-userdir.conf|Include /private/etc/apache2/extra/httpd-userdir.conf|' "$HTTPD_CONF" \
    || abort "httpd.conf の書き換えに失敗しました。"
echo "➔ 完了しました。"

#==================================================================
# 3. httpd-userdir.conf の書き換え(公開フォルダのアクセス許可)
#    変更前のファイルは httpd-userdir.conf.orig としてバックアップします
#==================================================================
echo ""
echo "【3/3】httpd-userdir.conf の設定"

if [ ! -f "${USERDIR_CONF}.orig" ]; then
    echo "➔ 変更前のファイルを ${USERDIR_CONF}.orig にバックアップします。"
    cp "$USERDIR_CONF" "${USERDIR_CONF}.orig" || abort "httpd-userdir.conf をバックアップできませんでした。"
else
    echo "➔ バックアップ(${USERDIR_CONF}.orig)は作成済みです。"
fi

# 同じ設定を二重に書き込まないよう、追記済みかどうかを先に確認します
if ! grep -q '<Directory "/Users/\*/Sites">' "$USERDIR_CONF"; then
    echo "➔ 公開フォルダのアクセス許可設定を末尾に追記中..."
    tee -a "$USERDIR_CONF" > /dev/null << 'EOF' || abort "httpd-userdir.conf への追記に失敗しました。"

# --- ユーザーごとのWeb公開機能(mod_userdir)のアクセス許可設定(setup-system.sh が自動追記) ---
<Directory "/Users/*/Sites">
    AllowOverride None
    Options None
    Require all granted
</Directory>
EOF
    echo "➔ 完了しました。"
else
    echo "➔ アクセス許可設定は既に追記済みです。"
fi

#==================================================================
# 4. 設定内容の検証と Apache の起動
#==================================================================
echo ""
echo "=================================================="
echo "➔ 設定ファイルに誤りがないか検証しています..."
if ! apachectl configtest > /dev/null 2>&1; then
    abort "設定ファイルの検証(configtest)でエラーが見つかりました。Apacheは起動していません。"
fi
echo "➔ 検証OK。Webサーバー(Apache)を起動します..."
apachectl start || abort "Apache の起動に失敗しました。"

#--- 完了メッセージ -----------------------------------------------
echo ""
echo "=================================================="
echo "  ✅ 全てのセットアップが完了しました!"
echo "=================================================="
echo ""
echo "■ 動作確認(1) Webサーバーの起動確認 ※今すぐ確認できます"
echo "  ブラウザで次のアドレスを開いてください。"
echo "    http://localhost/"
echo "  「It works!」と表示されれば、Webサーバーは正常に動作しています。"
echo ""
echo "■ 動作確認(2) 訓練生用Webスペースの確認"
echo "  次の手順で確認してください。"
echo "    手順1. システム設定からユーザーを1つ作成する"
echo "    手順2. そのユーザーで一度ログインする"
echo "          (この時にホームフォルダとSitesフォルダが作られます)"
echo "    手順3. 「Web開通ツール」を実行し、作成したユーザー名を入力する"
echo "    手順4. ブラウザで次のアドレスを開く"
echo "             http://localhost/~作成したユーザー名/"
echo "  「Welcome to your Web Space!」と表示されれば成功です。"
echo ""
echo "■ 今後の運用"
echo "  訓練生のユーザーを追加するたびに、上記の手順2〜3"
echo "  (本人が一度ログイン → Web開通ツールを実行)を行ってください。"
echo "  ※開通ツールを実行するまで、そのユーザーのページは表示されません。"
echo ""
