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
- wingetでのアプリのインストール(VS Code、7-Zip、1Password、WinSCP、WinMerge、Slack)
- Microsoft 365 Apps for business(64bit)のインストール。別のOfficeが入っている場合は変更せずエラーを表示する

別のリモートからcloneする場合は、先に`INIT_REPO_URL`を設定する。

```powershell
$env:INIT_REPO_URL = "https://example.com/.init.git"
```
