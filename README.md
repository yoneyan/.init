# init script
## 実行方法
### Windows
PowerShellで以下を実行する。

```powershell
irm https://raw.githubusercontent.com/yoneyan/.init/master/install.ps1 | iex
```

gitのインストール、`~/.init`へのclone(既にある場合はpull)、`windows-setup.ps1`の実行までまとめて行う。

別のリモートからcloneする場合は、先に`INIT_REPO_URL`を設定する。

```powershell
$env:INIT_REPO_URL = "https://example.com/.init.git"
```
