#!/bin/bash
#==================================================================
#  訓練生用 Webスペース開通ツール(Automator「シェルスクリプトを実行」用)
#------------------------------------------------------------------
#  ■ このツールがやること
#    指定したユーザーのホームフォルダに「通り道」の権限を設定し、
#    Webサーバー(Apache)が Sites フォルダを読めるようにします。
#      ・/Users/ユーザー名        → 701(他者は中身一覧不可、通過のみ可)
#      ・/Users/ユーザー名/Sites  → 705(閲覧可)
#      ・Sites/index.html         → 644(閲覧可)
#
#  ■ 前提
#    ・setup-system.sh によるApacheの設定が完了していること
#    ・対象ユーザーが一度ログイン済みであること
#      (初回ログイン時にホームフォルダとSitesが作成されるため)
#==================================================================

#--- 1. ユーザー名を入力させるポップアップ ------------------------
# ※キャンセルが押された場合は何もせず静かに終了します
TARGET_USER=$(osascript -e 'tell app "System Events" to text returned of (display dialog "Webスペースを開通する利用者さんのユーザー名を入力してください:" default answer "")' 2>/dev/null)

if [ -z "$TARGET_USER" ]; then
    exit 0
fi

#--- 2. 入力値のチェック(英数字・ピリオド・ハイフン・アンダースコアのみ) ---
if ! [[ "$TARGET_USER" =~ ^[A-Za-z0-9._-]+$ ]]; then
    osascript -e "tell app \"System Events\" to display dialog \"ユーザー名に使えない文字が含まれています。\n半角英数字で入力してください。\" buttons {\"OK\"} default button \"OK\" with icon stop"
    exit 1
fi

#--- 3. ホームフォルダの存在チェック ------------------------------
if [ ! -d "/Users/$TARGET_USER" ]; then
    osascript -e "tell app \"System Events\" to display dialog \"ユーザー「${TARGET_USER}」のホームフォルダが見つかりません。\n\n・ユーザー名の入力に間違いがないか\n・そのユーザーで一度ログインしたか\nを確認してください。\" buttons {\"OK\"} default button \"OK\" with icon stop"
    exit 1
fi

#--- 4. 管理者権限で権限を設定 ------------------------------------
# Sitesフォルダが無い場合(セットアップ前に作成されたユーザー等)は、
# このタイミングで作成して初期ページも配置します。
PRIV_CMD="
if [ ! -d /Users/$TARGET_USER/Sites ]; then
    mkdir /Users/$TARGET_USER/Sites
    echo '<h1>Welcome to your Web Space!</h1>' > /Users/$TARGET_USER/Sites/index.html
    chown -R $TARGET_USER:staff /Users/$TARGET_USER/Sites
fi
chmod 701 /Users/$TARGET_USER
chmod 705 /Users/$TARGET_USER/Sites
chmod 644 /Users/$TARGET_USER/Sites/index.html
"

if osascript -e "do shell script \"$PRIV_CMD\" with administrator privileges" > /dev/null 2>&1; then
    #--- 5a. 成功ダイアログ ---------------------------------------
    osascript -e "tell app \"System Events\" to display dialog \"${TARGET_USER} さんのWebスペースを開通しました!\n\n確認用アドレス:\nhttp://localhost/~${TARGET_USER}/\" buttons {\"OK\"} default button \"OK\" with icon note"
else
    #--- 5b. 失敗ダイアログ(キャンセル・認証失敗・コマンド失敗) ---
    osascript -e "tell app \"System Events\" to display dialog \"開通処理が完了しませんでした。\n\n・パスワード入力をキャンセルしませんでしたか?\n・管理者アカウントで実行していますか?\n\n解決しない場合は担当者にご連絡ください。\" buttons {\"OK\"} default button \"OK\" with icon stop"
    exit 1
fi
