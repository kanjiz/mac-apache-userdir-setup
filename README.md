# mac-apache-userdir-setup

macOS標準のApacheでユーザーごとのWeb公開機能(mod_userdir)を有効にし、訓練生一人ひとりに `http://localhost/~ユーザー名/` のWebスペースを提供するためのスクリプト集です。

## 構成

| ファイル | 役割 | 実行タイミング |
| --- | --- | --- |
| `setup-system.sh` | Apache全体の設定とユーザーテンプレートの整備 | Mac1台につき1回 |
| `setup-user.sh` | ユーザーごとの公開権限の設定(Automatorアプリの中身) | ユーザー追加のたび |

## 仕組み

macOSはホームフォルダの権限が `700` のため、Apacheは各ユーザーの `Sites` フォルダに到達できません。
そこで、全体の準備とユーザーごとの開通の2段構えで環境を作ります。

`setup-system.sh` は次を行います。

- ユーザーテンプレートに `Sites` フォルダと初期ページを配置する(以後に作成されるユーザー全員へ自動配布)
- `httpd.conf` で mod_userdir を有効化する
- `httpd-userdir.conf` に `/Users/*/Sites` のアクセス許可を追記する
- Apacheを起動する

変更前の設定ファイルは同じ場所に `.orig` としてバックアップされます。
設定済みの項目はスキップされるため、繰り返し実行しても安全です。

「Web開通ツール」(`setup-user.sh`)は、ダイアログで入力されたユーザーに対して次を行います。

- ホームフォルダを `701` に変更する(Apacheが通過できるようにする。中身の一覧は不可)
- `Sites` を `705`、`Sites/index.html` を `644` に変更する
- `Sites` が無い場合は作成し、初期ページを配置する

## 前提条件

- macOS標準のApacheが存在すること(`/etc/apache2`)
- 管理者権限のあるアカウントで作業すること

## 使い方

### 1. 初回セットアップ(Mac1台につき1回)

ターミナルで実行します。

```bash
sudo bash setup-system.sh
```

完了すると、動作確認の手順が画面に表示されます。

### 2. Web開通ツールの作成(初回のみ)

`setup-user.sh` はAutomatorアプリとして使います。

1. Automatorを起動し、書類の種類で「アプリケーション」を選ぶ
2. アクション「シェルスクリプトを実行」を追加し、次の2つを設定する
   - シェル: `/bin/bash` に変更する(初期値は `/bin/zsh`)
   - 入力の引き渡し方法: 初期値の「stdinへ」のまま変更しない
3. `setup-user.sh` の内容を貼り付ける
4. 「Web開通ツール」などの名前で保存し、デスクトップ等の分かりやすい場所に置く

### 3. ユーザー追加時の運用

1. システム設定でユーザーを作成する
2. そのユーザーで一度ログインする(この時にホームフォルダと `Sites` が作られます)
3. 「Web開通ツール」を実行し、ユーザー名を入力する
4. ブラウザで `http://localhost/~ユーザー名/` を開き、「Welcome to your Web Space!」の表示を確認する

## 動作確認

| アドレス | 期待される表示 | 確認できること |
| --- | --- | --- |
| `http://localhost/` | It works! | Apacheの起動 |
| `http://localhost/~ユーザー名/` | Welcome to your Web Space! | 対象ユーザーの開通 |

## 元に戻す

```bash
sudo cp /etc/apache2/httpd.conf.orig /etc/apache2/httpd.conf
sudo cp /etc/apache2/extra/httpd-userdir.conf.orig /etc/apache2/extra/httpd-userdir.conf
sudo apachectl stop
```

開通済みユーザーのホームフォルダを元の権限に戻す場合は、ユーザーごとに実行します。

```bash
sudo chmod 700 /Users/ユーザー名
```

## 注意事項

- ホームフォルダの `701` は「その他」に通過権限を与えるため、Apache以外の同一Mac上のユーザーも `Sites` 配下を閲覧できるようになります。共用の実習環境で、公開して問題ないファイルだけを置く運用を前提としています。
- macOSのメジャーアップデートで `/etc/apache2` 配下の設定が初期化される場合があります。表示されなくなったときは `setup-system.sh` を再実行してください。

## ライセンス

[LICENSE](LICENSE) を参照してください。
