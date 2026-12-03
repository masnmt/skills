## 証明書

証明書は、ホストの mkcert が発行する（`issue-certs.sh`）。mkcert の認証局を信頼したブラウザなら、警告は出ない。
認証局の秘密鍵はホストに置いたままで、コンテナには証明書と鍵（`certs/`。git の管理外）だけを渡す。

初めてなら、マシンに 1 回だけ次をする。

```sh
mkcert -install                       # 認証局を作り、このマシンの信頼ストアに入れる
```

**WSL2 では、それだけでは足りない。** ブラウザは Windows 側で動いているので、認証局を Windows の証明書ストアにも取り込む。

```sh
wslpath -m "$(mkcert -CAROOT)/rootCA.pem"     # Windows から見えるパスを出す
```

```powershell
# Windows の PowerShell
Import-Certificate -CertStoreLocation Cert:\CurrentUser\Root -FilePath <wslpath で出たパス>
```

取り込めたかは、Windows で `certmgr` を開き、「信頼されたルート証明機関」→「証明書」に `mkcert <利用者>@<ホスト名>` があるかで見る。
