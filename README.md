# PadSwitch

Magic Trackpad の接続先を、2台の Mac 間でワンクリックで切り替えるメニューバーアプリ。

- メニューバーのアイコンをクリックして切り替え
- Apple アカウントが異なる Mac 同士でも使える
- Apple Silicon 専用

## インストール

```sh
brew install --cask watahiki606/tap/padswitch
```

または [Releases](https://github.com/watahiki606/padswitch/releases) から zip をダウンロードして展開し、PadSwitch.app を「アプリケーション」フォルダへ移す。

## 使い方

新規ペアリングは、受け取る側の Mac 自身が行ったときだけ安定して成功する。そのため PadSwitch は
**両方の Mac にインストールし、双方向でセットアップする**必要がある。

初回のみ、次の準備をする。

1. トラックパッドを、普段主に使う方の Mac とペアリングしておく。もう一方の Mac とのペアリングは切り替えのたびに自動で行われるため不要
2. 両方の Mac でシステム設定を開き、「一般 > 共有 > リモートログイン」を ON にする
3. 両方の Mac に PadSwitch.app をインストールする

続いて、**両方の Mac それぞれで**、アプリの設定画面を表示される順番どおりに進める(相手のホスト名・ユーザー名には、もう一方の Mac の情報を入力する)。

1. **ステップ1**: トラックパッドを選ぶ
2. **ステップ2**: 相手 Mac のホスト名とユーザー名を入力し、①〜④のボタンを順に実行する
   - ① セットアップコマンドをコピーし、ターミナルに貼り付けて実行する。相手 Mac のパスワードを1回だけ入力する
   - ② 接続テスト
   - ③ 切り替え用プログラムを相手 Mac に配置
   - ④ 相手 Mac の Bluetooth 動作確認。失敗する場合は、相手 Mac の「システム設定 > プライバシーとセキュリティ > Bluetooth」で sshd を許可する
3. **ステップ3**: ログイン時起動を設定し、切り替えテストを実行する

以後はメニューバーのアイコンから切り替えられる。アプリを更新するときは両方の Mac で更新する。切り替え用プログラムも、各 Mac の PadSwitch が起動時に自動で入れ替える。どちらの Mac で押しても、今トラックパッドを持っている側が相手に渡す形で切り替わる。アイコンは塗りつぶしがこの Mac に接続中、枠のみが相手 Mac に接続中を表す。

## ビルド

```sh
Scripts/build-app.sh                       # build/PadSwitch.app を作成
cp -R build/PadSwitch.app /Applications/

swift build && swift test                  # 開発ビルド + テスト
```

### リリース

Developer ID 署名と公証を行い、配布用の zip を作る。初回に必要な証明書と認証情報の準備はスクリプト冒頭のコメントを参照。

```sh
Scripts/release.sh                         # build/PadSwitch-<version>.zip を作成
```

## 仕組み

Magic Trackpad はペアリング情報を1台分しか保持せず、待機中は無線でのペアリング要求も受け付けない。ただし、**接続中にペアリングを解除するとトラックパッドに解除が伝わり、発見可能モードに入る**。切り替えはこの性質を使う。

1. 現在接続中の Mac が、接続したままペアリングを解除する(トラックパッドが発見可能になる)
2. 受け取る側の Mac が即座にペアリングして接続する(Magic 系デバイスは確認操作が不要な方式のため自動で完了する)

新規ペアリングは**受け取る側の Mac 自身が実行したときだけ安定して成功する**ことを実機検証で確認している。相手から SSH 越しに操作すると、ペアリングは完了しても直後に切断されてしまうことが多い(iCloud 経由の設定同期に失敗した際の macOS 側の挙動と見られる)。そのため「取る」操作では、こちらが直接ペアリングするのではなく、**トラックパッドを持っている側の Mac に「渡す」処理を実行してもらう**形にしている。相手 Mac へは SSH でその実行を依頼するだけで、実際のペアリングは常に受け取る本人の Mac 上で完結する。

```
[Mac A: PadSwitch.app]  ── ssh ──▶  [Mac B: PadSwitch.app]
  「渡す」: A がローカルで解除          A から見て「渡す」先が B
           → B に SSH でペアリングを依頼    → B はローカルでペアリング(安定)

[Mac A: PadSwitch.app]  ◀── ssh ──  [Mac B: PadSwitch.app]
  「取る」: A が B に「渡して」と依頼   B が自分の「渡す」処理を実行
                                    (B がローカルで解除 → A に SSH でペアリングを依頼)
```

このため PadSwitch は両方の Mac にインストールし、双方向で SSH セットアップを行う必要がある(片方だけに CLI を置く方式は使えない)。

- 各ステップは結果を検証しながらリトライする。渡すのに失敗した場合は自動でこちらに接続し直すため、トラックパッドがどちらからも操作できなくなることはない
- SSH 鍵は専用に生成し、相手側 authorized_keys には restrict と強制コマンド付きで登録する。この鍵ではトラックパッドの切り替えに関する操作しかできない

## CLI

`padswitch-cli` は単体でも使える。

```
padswitch-cli list [--json]        ペアリング済みデバイス一覧
padswitch-cli status <address>     接続状態を表示。exit 0 が接続中、3 が未接続
padswitch-cli connect <address>    接続。ペアリング済みであることが前提
padswitch-cli pair <address>       ペアリング。相手が発見可能モードのときのみ成功する
padswitch-cli release <address>    接続中にペアリング解除して発見可能モードにする
padswitch-cli give <address>       この Mac の設定上の相手へ渡す(release→相手でペアリング)
padswitch-cli disconnect <address>
padswitch-cli selfcheck            Bluetooth権限とペアリング一覧を表示
padswitch-cli discover             周辺の発見可能なデバイスを探索(診断用)
```
