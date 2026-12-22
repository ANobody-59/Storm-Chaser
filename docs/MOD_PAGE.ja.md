# Storm Chaser: mod page text (Japanese, ja)

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

---

**アイデア・バグ報告：** https://github.com/ANobody-59/Storm-Chaser/issues （ここのコメントも読んでいます）

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** **（このModは100%バイブコーディングで作られています。）** コードの1行1行から、このMod用に作られたアセットまで、すべてAI（Claudeとそのサブエージェント）が書いたものです。ディレクションとテストプレイはA Nobodyが担当しました。

レオニダ中でハリケーンと実験的な竜巻を追いかけ、スマホで撮影し、目の前の光景にリアクションするライブチャットへ配信して、映像を売って本物のゲーム内マネーを稼ごう。

**機能**
- トロピカルストームからカテゴリー5までの嵐（それぞれ5つのゾーンと、それに合った天候付き）
- EF2・EF4の竜巻 [EXPERIMENTAL]（実験的）
- Snapmatic風のLIVEオーバーレイ付きスマホ撮影（視聴者、投げ銭、ストームチャット）
- 映像ライブラリ。映像は本物のゲーム内マネーで売れます
- Chaser HQパネル（F6）：配信開始、映像の販売、チェイス車両の購入、設定
- VISE Menu内のStorm Chaserページ（F4 > Extensions & Custom Menus）：嵐、配信、車両、設定
- フォトモードのスクショ用撮影ポーズ（VISE Menuのページから）
- チェイス車両7台。近所のドライバーが届けてくれます（F8）
- バンのレーダーステーション（F7）
- 風、突風、転倒、落雷、飛んでくるがれき
- 目の近くと予報進路沿いで鳴るストームサイレン
- 目の近くでは歩行者や車がパニックに
- オプション・未テスト：本物のTwitchチャットをオーバーレイに表示。チャットフィルター付きで、Twitch側のモデレーションも引き継ぎ（実際の配信ではまだ試していません）

**必要環境**
- GTA VI ビルド 1.0.2.1
- VISE 0.9.1（Luauスクリプト対応）
- `vise.ini` で `frame_gen_compat = off` に設定（フレーム生成がオフになります。オーバーレイに必要です）

**既知の制限**
- フレーム生成はオフ必須（`frame_gen_compat = off`）。フレーム生成対応のUIを予定しています
- 車内ではスマホのカメラが使えません（ゲーム側でブロック）。代わりにチェイス車両のドラレコで撮影します
- 竜巻は実験的機能です。漏斗雲が暗く見え、まだ少し脈打ちます
- Twitchチャットは実際の配信ではまだテストしていません

**インストール：** `scripts` フォルダをVISEフォルダにコピーしてください。Twitchチャットを使う場合は、`plugins` 内の2つのファイルもVISEの `plugins` フォルダにコピーし、`storm_twitch.ini` にチャンネル名を入力してください。

**安全なの？**
- このModはプレーンテキストのLuauスクリプトと、画像・サウンド・フォントでできています。
- 唯一のプログラムファイルはオプションのTwitchプラグインで、公開ソースからGitHub Actionsでビルドされています。
- VirusTotal、Twitchプラグイン：VIRUSTOTAL-LINK
- VirusTotal、ダウンロード全体：VIRUSTOTAL-LINK
- プラグインはコード署名されていないため、一部のウイルス対策ソフトが検出する場合があります。オプションなので、気になる場合は入れなくてOKです。

**ソースコード・ドキュメント：** https://github.com/ANobody-59/Storm-Chaser

**バグ・アイデア：** https://github.com/ANobody-59/Storm-Chaser/issues （バグ報告にはVISEフォルダ内の `vise.log` を添付してください）

**クレジット：** A Nobody（制作者）。コード：Claude（Anthropic）とそのサブエージェント。Barlowフォント：The Barlow Project Authors（SIL Open Font License）。VISEをベースに制作。

Storm Chaserはファンメイドのmodであり、Rockstar GamesおよびTake-Two Interactiveとは一切関係がなく、承認も受けていません。
