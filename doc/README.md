## 20151119_点滅回路

<!-- source: 2303135313131393f57e289b6ebb585eb9e98e7bfa -->
<!-- timestamp: 2015-11-20 00:04:17 -->
### マインクラフト点滅回路

![2015-11-19_21.21.59.png](20151119_点滅回路.files/2015-11-19_21.21.59.png)

- 設置の際、手前の方が稼働レバー側になる
- リピーターのレバーの方が In 。固定側が Out。Out 側への信号は In 側より少し遅れる
- レッドストーントーチは設置した「ブロック」に入力が入ると Off になる

#### 節約バージョン

![2015-11-20_00.01.07.png](20151119_点滅回路.files/2015-11-20_00.01.07.png)
## 20151103_1456

<!-- source: 2303135313130333f513435363 -->
<!-- timestamp: 2015-11-03 18:38:29 -->
### VisualStudio 2010 の C++ で foreach モドキを使う

auto が使えるからね

```
###include <vector>
###include <iostream>

###define FOREACH(i,t) for(auto i=(t).begin() ; i != (t).end() ; i++ )

int main()
{
    std::vector<int> table;

    table.push_back(1);
    table.push_back(2);

    FOREACH(i,table){
        std::cout << *i << "\n";
    }
    return 0;
}
```

g++ の場合は、コンパイルオプションで -std=c++11 などが必要（[参考](http://blog.livedoor.jp/xaicron/archives/54441581.html)）

```
g++ -std=c++11 foo.cpp 
```

しかし、でかくなるなぁ
```
$ ls -l a.exe
-rwx  2735656 2015-11-03 14:53 a.exe*
```

#### 追記

foreach 自体はダメだけど、VC++ では、こういうのがいけるらしい
（[ソース](http://faithandbrave.hateblo.jp/entry/20070807/1186499965)）

```
###include "stdafx.h"
###include <vector>
###include <iostream>


int _tmain(int argc, _TCHAR* argv[])
{
	std::vector<int> list;

	list.push_back(1);
	list.push_back(2);

	for each(int i in list){
		std::cout << i << std::endl;
	}
	return 0;
}
```

g++ ではダメっぽいので、独自拡張になるのかな
## 20151025_1642

<!-- source: 2303135313032353f513634323 -->
<!-- timestamp: 2015-10-25 17:30:02 -->
### nyagos のクラッシュ問題

nyagos はパイプライン上での平行動作を goroutine で行っていますが、
各 goroutine 上から同じ Lua インスタンスを参照しているため、
lua53.dll 側でクラッシュが発生するという問題がありました。

対応案として

- goroutine ごとに、別の Lua インスタンスを作成する
- 別の言語処理系を使う
- nyaos-3000 のように、シェルそのものの機能を強化する

などを考えました。

最初の Lua インスタンスで設定されたデータを、
別の Lua インスタンスで参照するには、
Lua インスタンスをクローンが必要ですが、
現状、そのような API はなく、自前でコピーが必要です。

が、すべての変数・関数のコピーを nyagos.exe 側でパイプラインを作るたびに
毎回行うのはコストがかかります。
そこでテーブル `nyagos` 以下すべてを Lua の静的テーブルではなく、
メンバーを Go 側で管理する動的テーブルにします。

これにより、１個のメンバーの出し入れについては若干コスト高になるものの、
goroutine を立ち上がる際にかかるコストは減ります。

ところが… nyagos.alias 以下についても同様なアプローチを行った時、
新たにクラッシュする問題が発生してしまいました。
Lua の関数については、関数のアドレスをそのままコピーしても動作しません。
そこで nyagos.alias に関数を代入する際に、関数定義のバイナリダンプを
[lua_dump](http://www.lua.org/manual/5.3/manual.html#lua_dump)で取得して、Go側のマップに保存し、
nyagos.alias を参照する際に、そのバイナリダンプを
[lua_load](http://www.lua.org/manual/5.3/manual.html#lua_load) で新インスタンスにロードするようにしました。

が、なぜか、ロードの際に panic が発生します。

この関数のバイナリダンプとロードの仕組みは、もともとはファイルに保存するための
仕組みなので、根本的に使い方がおかしいとは思えないのですが、
なかなか原因が分かりませんでした。

やむをえず、(2),(3) のアプローチをしばらく検討していましたが、
新たなカスタマイズ方法を新設するわけですから、
そう簡単に進捗はありません。

そのまま、決定打のないまま、2,3週間ほど、マインクラフトで遊んでウダウダしていました。

<hr>

nyagos の開発は 64bit 版をリリースしてからは、基本 64bit 環境で行っていました。
今日、ふと、32bit環境でビルドしてみたところ、panic せず、正常動作するではないですか。

ということは、手法そのものは間違っていないことになります。
また、nyagos 側では Lua に渡すポインタ幅は uintptr を使っているため、環境の bit に依存しないはずです
（が、一応見直しました）

ということは lua_load 側に何らかの問題がありそうです。ですが、

- lua 5.3.1 の更新履歴にもそのような修正はない
- さくっとググってみたところでは、特に不具合の情報はない
- ソースは全てを知っている… **そんなのすぐわかるかい！**

これは 64bit 版を放棄するしかないか、いや、それは何か本末転倒のような気がする…
と思いながら、Lua のマニュアルを見ていたところ、
[luaL_loadbufferx](http://www.lua.org/manual/5.3/manual.html#luaL_loadbufferx)
という関数が目に入りました。

通常、lua_load はバイナリダンプをロードするのに、コールバック関数を呼び出します。
luaL_loadbuffer* は、コールバックではなく、バイナリダンプのアドレスとサイズを直接与えることができる
（標準の）ツール関数です。

こちらを使ってみたところ、ビンゴでした。64bit版でも panic が発生しません。

<hr>

というわけで、ようやく作業再開です。が、マインクラフトにうつつをぬかしている間に
どこまでやったかわからなくなってしまいました。
これはこれで困ったものですが、まぁ、何とかなるでしょう。
## 20151014_1145

<!-- source: 2303135313031343f513134353 -->
<!-- timestamp: 2015-10-14 11:47:18 -->
### [AutoCad] プロファイルを作成する

- コマンドラインから「option」→ ダイアログが開く
- プロファイルタブを選択
- リストに追加

これで多分現在の設定が新規プロファイルになるはず

## 20151009_1404

<!-- source: 2303135313030393f513430343 -->
<!-- timestamp: 2015-10-09 14:11:18 -->
### mklink を UNIX 風にするラッパーバッチ

ハードリンク・シンボリックリンクを作る mklink を UNIX 風にするラッパー

```
$ ln.cmd [-s] SOURCE DESTINATION
```


- 「`-s`」 を付けないと、ハードリンク(ファイル) or ジャンクション(ディレクトリ)
- 「`-s`」 を付けると、シンボリックリンク(UAC昇格のと合わせがあるよ)

#### `ln.cmd`

```
@if (0) == (0) echo off
SETLOCAL ENABLEDELAYEDEXPANSION
set "ARGV="
for %%I in (%*) do set ARGV=!ARGV! "%%~I"
cscript //nologo /E:JScript "%~f0" %ARGV%
endlocal
exit /b %ERRORLEVEL%
@end
var args = WScript.Arguments

if( args.length < 2 ){
    WScript.Echo("Usage: ln.cmd [-s] SOURCEFILE(s) TARGET");
    WScript.Quit(1);
}

var fsObj = new ActiveXObject("Scripting.FileSystemObject");
var start = 0;
var symbolic = false;
if( args.Item(0) == "-s" ){
    symbolic = true;
    ++start;
}
var src = [];
for(var i=start ; i < args.length-1 ; i++ ){
    src.push( fsObj.GetAbsolutePathName(args.Item(start+i)) );
}
var dst = fsObj.GetAbsolutePathName(args.Item(args.length-1));

function makeparam(src1,dst1){
    var result="";
    if( fsObj.FolderExists(dst1) ){
        result = '"' + fsObj.BuildPath(dst1,fsObj.GetFileName(src1)) + '" ';
    }else{
        result = '"' + dst1 + '" ';
    }
    result += '"' + src1 + '" ';
    return result;
}

var param="/c ";
if( symbolic ){
    for(var i=0 ; i < src.length ; i++ ){
        if( i > 0 ){
            param += "& ";
        }
        param += (fsObj.FolderExists(src[i]) ? "mklink /D " : "mklink ");
        param += makeparam(src[i],dst);
    }
    var shellApp = new ActiveXObject("Shell.Application");
    shellApp.ShellExecute("cmd.exe",param,"","runas");
}else{
    for(var i=0 ; i < src.length ; i++ ){
        if( i > 0 ){
            param += "& ";
        }
        param += (fsObj.FolderExists(src[i]) ? "mklink /J " : "mklink /H ");
        param += makeparam(src[i],dst);
    }
    var wshell = new ActiveXObject("WScript.Shell");
    var oExec = wshell.Exec("cmd.exe " + param);
    while( oExec.Status == 0 ){
        WScript.Sleep(100);
    }
}
WScript.Echo("cmd.exe " + param);
WScript.Quit(0);
// vim:set ft=JavaScript:
```
