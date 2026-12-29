# 画面の丸い太字

名前・数・ボタンに M PLUS Rounded 1c（Black）を使う。ライセンスは SIL Open Font License 1.1（`App/Resources/Fonts/OFL.txt`。アプリの中にも入る）。

元のファイルは約 3.6 MB あるので、かな・英数字と、画面に出す漢字だけを抜き出して `App/Resources/Fonts/RoundedMplus1c-Black-subset.ttf` に置いている。画面に新しい漢字を足したら、`chars.txt` に足して作り直す（足し忘れると、その字だけ OS の書体になる）。

```sh
pip install fonttools
# 元のファイル: https://fonts.google.com/specimen/M+PLUS+Rounded+1c の Black
pyftsubset MPLUSRounded1c-Black.ttf --text-file=store/font/chars.txt --name-IDs='*' --layout-features='*' \
  --output-file=App/Resources/Fonts/RoundedMplus1c-Black-subset.ttf
```
