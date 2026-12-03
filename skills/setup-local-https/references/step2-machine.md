# Step 2: マシンの準備（mkcert の認証局を、ブラウザが信頼するまで）

マシンごとに 1 回でよい。済んでいるかを確かめ、足りないところの手順を示す。

**このスキルは、マシンの信頼ストアを変えない。** スキルが流すのは、読むだけの確認（下のコマンド）だけ。
変える操作（mkcert を入れる・`mkcert -install`・Windows への取り込み）は、**手順を示して利用者に流してもらう。** 代わりに流さない。
マシン全体に効き、ふつうは 1 度しか要らない操作なので、利用者が中身を見て流すほうがよい。
証明書の発行（Step 3 の `issue-certs.sh`）は、今ある認証局を使うだけで信頼ストアを変えないので、スキルが流す。

## mkcert があるか・認証局があるか

```bash
command -v mkcert && mkcert -version
ls "$(mkcert -CAROOT)"        # rootCA.pem と rootCA-key.pem があれば、認証局は作ってある
```

- **mkcert が無い**: 入れ方を利用者に示して止まる（Debian・Ubuntu なら `sudo apt install mkcert libnss3-tools`、macOS なら `brew install mkcert`。macOS の Firefox で使うなら `brew install nss` も）。勝手に入れない
- **認証局が無い**: 利用者に `mkcert -install` を流してもらう（認証局を作り、このマシンの信頼ストアに入れる）。**次の出力が出たら、信頼ストアに入っていない**:

```
Note: the local CA is not installed in the system trust store.
Note: the local CA is not installed in the Firefox and/or Chrome/Chromium trust store.
Run "mkcert -install" for certificates to be trusted automatically ⚠️
```

`mkcert -install` は sudo を求めることがある（システムの信頼ストアに書くため）。Claude Code の中なら、利用者が `! mkcert -install` と打てば、その出力がこの会話に残る。

**気付くのは、ブラウザで開いて警告が出たとき。** 確かめずに進めると、Step 4 の最後で初めて分かる。

## macOS の場合: キーチェーンに入っているか

macOS では、`mkcert -install` が認証局をシステムのキーチェーン（`/Library/Keychains/System.keychain`）に入れる。管理者のパスワードを求められる。
Safari と Chrome はキーチェーンを読む。Firefox は読まないので、`brew install nss` を入れてから `mkcert -install` を流すと、Firefox にも入る。

入っているか（読むだけ）:

```bash
security find-certificate -a -c mkcert -Z /Library/Keychains/System.keychain | grep -E 'SHA-1|"labl"'
openssl x509 -noout -fingerprint -sha1 -in "$(mkcert -CAROOT)/rootCA.pem"
```

1 つ目に出る `SHA-1` のどれかが、2 つ目の指紋（`:` を除いたもの）と同じなら、今の認証局が入っている。
出なければ、利用者に `mkcert -install` を流してもらう。

macOS の `mkcert -CAROOT` は `~/Library/Application Support/mkcert` で、パスに空白を含む。コマンドに渡すときは引用符で囲む。

## WSL2 の場合: Windows にも入れる

**`mkcert -install` だけでは足りない。** 入るのは WSL（Linux）側の信頼ストアで、**ブラウザは Windows 側で動いている**ので届かない。
`rootCA.pem` を Windows の証明書ストアにも取り込む。

WSL2 かどうか:

```bash
grep -qi microsoft /proc/version && echo WSL
```

取り込んであるか（読むだけ。Windows の PowerShell を WSL から呼ぶ）:

```bash
powershell.exe -NoProfile -Command \
  "Get-ChildItem Cert:\CurrentUser\Root | Where-Object Subject -like '*mkcert*' | Select-Object Subject, NotAfter"
```

`mkcert <利用者>@<ホスト名>` の行が出れば、取り込んである。**行が出ても、今の認証局と同じものかは確かめる** — 別のマシンや作り直す前の認証局の行が残っていることがある。
`openssl x509 -noout -subject -enddate -in "$(mkcert -CAROOT)/rootCA.pem"` と見比べる。

無ければ、Windows から見えるパスを出し、PowerShell で取り込む。

```bash
wslpath -m "$(mkcert -CAROOT)/rootCA.pem"
# → //wsl.localhost/<ディストリ名>/home/<利用者>/.local/share/mkcert/rootCA.pem のような UNC パス
```

```powershell
# Windows の PowerShell
Import-Certificate -CertStoreLocation Cert:\CurrentUser\Root -FilePath <wslpath で出たパス>
```

**取り込みは利用者に流してもらう。** Windows の信頼するルート証明機関を書き換える操作で、確認のダイアログも Windows 側に出る。`powershell.exe` で代わりに流さない。

取り込めたかは、上の `Get-ChildItem` を流し直すか、Windows で `certmgr` を開き、「信頼されたルート証明機関」→「証明書」に `mkcert <利用者>@<ホスト名>` があるかを見る。

**Firefox は Windows の証明書ストアを読まないことがある。** Firefox で警告が出たら、Firefox の設定で `security.enterprise_roots.enabled` を `true` にする（Windows のストアを読ませる）か、Firefox の証明書マネージャーで `rootCA.pem` を取り込む。

## 次

`references/step3-generate.md` を読む。
