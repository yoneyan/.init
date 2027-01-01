# init script
## 実行方法
### Windows
PowerShellで以下を実行する。

```powershell
irm https://raw.githubusercontent.com/yoneyan/.init/master/install.ps1 | iex
```

gitのインストール、`~/.init`へのclone(既にある場合はpull)、`windows-setup.ps1`の実行までまとめて行う。

`windows-setup.ps1`では以下を行う。再実行すると最新版に更新される。

- ssh configの配置
- wingetでのアプリのインストール(VS Code、7-Zip、1Password、Chrome、WinSCP、WinMerge、Slack、OpenClaw)
- Microsoft 365 Apps for business(64bit)のインストール。別のOfficeが入っている場合は変更せずエラーを表示する
- WSL2へのUbuntu 26.04のインストール。既にある他のディストリビューションは変更しない

WSLを初めて使うPCでは、Windowsの再起動後にもう一度実行するとUbuntuがインストールされる。その後`wsl -d Ubuntu-26.04`でユーザーを作成し、Ubuntuの中で下記のWSL2の手順を実行する。

OpenClawはアプリ(OpenClaw Companion)のインストールまで行う。初期設定は、スタートメニューから起動して画面の案内に従う。

別のリモートからcloneする場合は、先に`INIT_REPO_URL`を設定する。

```powershell
$env:INIT_REPO_URL = "https://example.com/.init.git"
```

### Mac / Ubuntu / WSL2
ターミナルで以下を実行する。OSを判定して、`mac-setup.sh`、`ubuntu-setup.sh`、`wsl2-setup.sh`のいずれかを実行する。

```shell
bash -c "$(curl -fsSL https://raw.githubusercontent.com/yoneyan/.init/master/install.sh)"
```

curlがない場合(Ubuntuの初期状態など)は以下を実行する。

```shell
bash -c "$(wget -qO- https://raw.githubusercontent.com/yoneyan/.init/master/install.sh)"
```

- MacではLimaもインストールする。VMは作成しないので、使うときに`limactl start`を実行する
- Mac・Ubuntuでは1PasswordとChromeもインストールする。WSL2ではWindows側のものを使う
- rootではなく普段使うユーザーで実行する。途中でパスワードを聞かれることがある
- 既存の設定ファイルと内容が違う場合は、`.bak`を付けてバックアップしてから置き換える
- 一部の処理に失敗しても最後まで続け、失敗した処理を最後に表示する
- 別のリモートからcloneする場合は、先に`export INIT_REPO_URL=...`を実行する
