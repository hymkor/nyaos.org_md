## git-memo

<!-- source: 769647d2d656d6f6 -->
<!-- timestamp: 2015-12-01 14:34:23 -->
### 日本語ファイル名を git status で化けないようにする

```
git config --global core.quotepath false
```

* [git/日本語ファイル名をgit statusなどで表示する方法](http://tobysoft.net/wiki/index.php?git%2F%C6%FC%CB%DC%B8%EC%A5%D5%A5%A1%A5%A4%A5%EB%CC%BE%A4%F2git%20status%A4%CA%A4%C9%A4%C7%C9%BD%BC%A8%A4%B9%A4%EB%CA%FD%CB%A1)

### UTF16ファイルの diff を取るようにする

```
$ type .gitattributes
*.frm diff=utf16
$ git config diff.utf16.textconv 'iconv -f utf-16 -t utf-8'
```

* [GitでUTF-16なテキストファイルのdiffを表示する](http://genjiapp.com/blog/2014/07/26/git-diff-utf-16-text-files.html)