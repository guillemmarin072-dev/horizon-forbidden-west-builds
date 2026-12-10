# Horizon Forbidden West ビルド（Java・データベース不要）

🌐 **公開サイト:** [サイトを開く](https://guillemmarin072-dev.github.io/horizon-forbidden-west-builds/) · [Español](https://guillemmarin072-dev.github.io/horizon-forbidden-west-builds/es/) · [English](https://guillemmarin072-dev.github.io/horizon-forbidden-west-builds/en/) · [日本語](https://guillemmarin072-dev.github.io/horizon-forbidden-west-builds/ja/)

🌍 **Idiomas / Languages / 言語:** [Español](README.md) · [English](README.en.md) · [日本語](README.ja.md)

選んだ進行度に合わせて、Horizon Forbidden West の**クラスとビルド**をおすすめするウェブサイトです。
データは Game8 の「おすすめビルド攻略」を元にしており、アプリ内の JSON ファイルに入っています。
**データベースも Maven も外部ライブラリも不要です。** 必要なのは JDK だけです。

- 6クラス（ハンター、戦士、サバイバー、マシンマスター、インフィルトレーター、トラッパー）× 5段階（序盤、中盤、終盤、クリア後、ニューゲーム＋・DLC）＝ **30ビルド**
- **164アイテム**（武器115、防具49）のカタログ。種類、レアリティ、入手元（本編、アリーナ、ニューゲーム＋、焦熱の海辺、予約特典）で絞り込めます
- 「ニューゲーム＋・DLC」は自分のステータスで作ったオリジナルのビルドで、残り4段階は Game8 を元にしています
- 進行度とクラスを選ぶと、完成したビルドまで順番に案内します。

## 必要なもの
JDK 17 以上（`java -version` と `javac -version` が 17 以上を表示すること）。

## 起動
```bash
./run.sh            # Linux / macOS     （Windows: run.bat）
```
http://localhost:3000 を開きます。別のポートを使う場合: `PORT=8080 ./run.sh`（Windows では `run.bat` の前に `set PORT=8080`）。

スクリプトは `out/` フォルダにコンパイルして起動します。1つのファイルにまとめたい場合:
```bash
mkdir out && javac --release 17 -d out $(find src/main/java -name '*.java')
cp -r src/main/resources/. out/
jar --create --file hfw-builds.jar --main-class com.hfw.builds.Main -C out .
java -jar hfw-builds.jar
```

## テスト
```bash
./test.sh           # Windows: test.bat
```
JSON リーダー、データの検証、おすすめ機能、セーブリーダー、API 全体を確認します（サーバーを起動して HTTP で問い合わせます）。
テストの説明文はスペイン語のままで、データと画面は日本語です。

## 構成
```
run.sh / run.bat / test.sh / test.bat
src/main/java/com/hfw/builds/
  Main.java          JDK の HTTP サーバー: REST API + 静的ファイル
  Catalog.java       hfw-data.json をメモリに読み込み、すべての参照を検証
  Recommender.java   クラスのスコア計算
  SaveReader.java    セーブ（.dat）を読み、カタログのどのアイテムが含まれるかを調べる
  Model.java         API のオブジェクト
  Json.java          最小限の JSON 読み書き（ライブラリなし）
src/main/resources/
  hfw-data.json      すべてのデータ（ビルド、アイテム、スキル、勇技）
  static/            index.html, styles.css, app.js, save.js, hfw-uuids.json, img/
src/test/java/com/hfw/builds/SelfTest.java
```

## API
- `GET /api/meta` · 進行度、クラス、スタイル
- `GET /api/recommend?phase=late&styles=stealth,ranged` · 相性順のクラスと、その進行度のビルド
- `GET /api/builds/{class}/{phase}` · ビルドの詳細
- `GET /api/items?category=&rarity=&origin=&q=` · 装備カタログ（フィルターは任意。`q` は名前検索）
- `GET /api/valor-surges` · 12種類の勇技とそのランク
- `GET /api/save` · このPCの最新のセーブを読み、含まれるカタログのアイテム名を返す（なければ 404 `no-save`）

コード: 進行度 `early`, `mid`, `late`, `post`, `ngplus`、スタイル `ranged`, `melee`, `stealth`, `traps`, `machines`, `defensive`、
クラス `hunter`, `warrior`, `survivor`, `machine-master`, `infiltrator`, `trapper`。

## データの編集
`src/main/resources/hfw-data.json` を編集して再起動します。構造:
- `items`: 名前 → オブジェクト。`category`（防具は `Outfit`）、`rarity`、`origin`（`base`, `arena`, `ngplus`, `dlc`, `preorder`）、
  `armorType`（防具のみ）、`howToGet`、任意で `statsLevel`（`max` = レベル5、`base` = 未強化）、`stats`（行のリスト）、`note`。
  読み込み時にレアリティ、入手元、防具タイプが検証されます
- `skills`: クラスごとのスキル。`valorSurges`: 名前、クラス、ランク（SS, S, A, B）、説明
- `builds`: クラスと進行度ごとに1つ。`items`, `weaponMods`, `outfitMods`, `skills`, `follow`（その後に優先するスキル）、
  `skillNote`（任意）、`valor`（`[名前, 主力か]` のリスト）
- `classStyles`: 各クラスと各スタイルの相性（0〜3）。Game8 ではなく独自の判断です。

起動時にファイルを検証し、アイテムやスキルが欠けているとどれかをエラーで知らせます。編集後は `./test.sh` を実行してください。
ゲームに存在するアイテムを追加する場合は、セーブリーダーが見つけられるよう `static/hfw-uuids.json` にその UUID も追加してください。

## 自分のセーブ（セーブリーダー）

自分の**レベル**を入力すると、今の進行度を提案します: 1〜10 序盤、11〜20 中盤、21〜30 終盤、31〜40 クリア後、41以上 ニューゲーム＋・DLC。セーブを読み込むと、持っている装備に応じてその進行度のビルドが上位に表示されます。レベルは手入力で（セーブからはまだ読み取れません）、ブラウザに記憶されます。

Horizon Forbidden West のセーブを読み込み、持っている武器と防具に印を付け、今すぐ組めるビルドと足りないものを表示します。

- **仕組み:** セーブ（`.dat`）は暗号化されておらず、ゲームが知っている各オブジェクトの UUID を保存しています。`static/hfw-uuids.json` がカタログの各アイテムとその UUID を結び付け、ページがファイル内を検索します。
- **Java 版（自分のPC）:** サイトを開くと、`Documents\Horizon Forbidden West Complete Edition\<id>\`（または `Horizon Forbidden West`）にある最新のセーブを自動で読みます。別のフォルダ: `HFW_SAVE_DIR=パス`。
- **静的版（GitHub Pages）:** 「セーブをアップロード（.dat）」ボタン。ファイルはブラウザ内で読まれ、サーバーには送信されません。
- `quicksave`、`autosave`、`courtesysave`、`manualsave` を使い、`profile.dat` は使わないでください。
- 制限: セーブに含まれるアイテムは検出できますが、強化レベルは分かりません。ゲームデータのない17アイテムは対象外です。

## メモ
- Game8 の攻略は2022年3月のもので、その後の変更や DLC「焦熱の海辺」は反映されていません。
- 説明文は日本語に書き直してあります。アイテム、スキル、強化の名前はゲーム内の日本語名で、ゲームファイルから取得できなかった一部の名前は手作業で補っています。ゲーム内で確認してください。
- 伝説の武器の種類（例: *Forgefall* ＝ 長弓）は、Game8 の伝説武器のページにステータスがなかったため、PowerPyx と照合しました。

## アートブックの背景

ページはダークテーマのみです。背景は選んだ進行度に応じてフェードで切り替わり、各ビルドのヘッダーにはそのクラスのイラストを使います。13枚の WebP 画像は `src/main/resources/static/img/` にあります:

- 進行度: `phase-early|mid|late|post|ngplus.webp`
- クラス: `class-hunter|warrior|survivor|machine-master|infiltrator|trapper.webp`
- バンド: `band-surges.webp`, `band-gear.webp`

画像を変えるには、同じ名前の別の WebP に置き換えます。`SelfTest` は、参照されている `img/*.webp` がすべて存在し、`image/webp` として配信されることを確認します。
イラストは Guerrilla と Sony Interactive Entertainment に帰属し、ファンとしての個人利用に限って使っています。

## ゲームから抽出したデータ

遠距離武器のステータスは wiki ではなく、Odradek（`odradek export`）で読んだゲームファイルから取得しています:

- `stats`: レベル5の武器の効果。`baseStats`: 購入時（レベル0）の効果。
- `upgrades`: 強化レベルごとの新しい効果、強化ショットの解放の有無、素材リスト（`cost`）。
- `buyCost`: ゲームが示している場合の、素材での基本購入価格。
- `sellValue`: 金属の破片での売却価格。

ゲーム内のスクリーンショット（レベル5の「爆発の鍛冶場」と「イリヴの破滅」）と照合し、数値が一致することを確認しました。
Game8 のリストのうち16個の武器は、エクスポートしたファイルに名前がなくゲームデータがありません
（`Wings of the Ten`、`Regalla's Wrath`、`Cleaving Sharpshot Bow` など）。それらは元のデータのままです。
近接武器（槍）は意図的に対象外です。

## 装備リストとアイテムの詳細

最終リストは武器または防具のクラスごとにまとめ、各クラスの中ではレアリティの低い順に並べます。アイテムを押すと詳細が開きます:
レベル選択（0〜5）、そのレベルの効果をバーで表示、レベルごとの相対ダメージのグラフ（JSON の `chart` フィールド）。
画像はゲームから抽出した武器アイコンです（JSON の `image`）。同じ武器のバリエーションはアイコンを共有します。アイコンがない防具は4つだけです（Oseram Artificer、Tenakth High Marshal、Tenakth Reaver、Tenakth Vindicator）。

## カート

各アイテムには固定用の星（詳細に「カートに追加」ボタンも）があります。隅の「カート」ボタンでクラスごとにまとめた一覧が開き、
「どこまで強化するか」のレベル選択、必要素材の合計（購入＋強化）、リストをテキストでコピーするボタンがあります。
ブラウザに保存されます（`localStorage`）。ブラウザが許可しない場合、カートはページを再読み込みするまで動作します。

## 防具（ゲームデータ）
強化できる45個の防具には、レベルごとの強化（スキルと素材）と、ゲームから抽出したスキルレベルのグラフ（`chart.unit = "level"`）があります。耐性は引き続き Game8 とスクリーンショットが元です（`baseStats` / `stats`）。

## 静的サイト（GitHub Pages）

`docs/` フォルダには、Java サーバーなしの同じサイトが入っています。`static-api.js` が、以前 `/api/*` が返していた内容を `hfw-data.json` からブラウザ内で返します。各言語は `docs/es/`、`docs/en/`、`docs/ja/` にあります。インタラクティブなツールに加えて、各言語にはビルドごと（`builds/`）とアイテムごと（`gear/`）の静的ページ、hreflang 付きの `sitemap.xml`、`llms.txt` が含まれ、検索エンジンや AI が JavaScript を実行せずに内容を読めます。

## クレジット

- ゲームデータ（ステータス、強化、コスト、アイコン）は、**ShadelessFox** さんの [Odradek](https://github.com/ShadelessFox/odradek) で抽出しました。
- Horizon Forbidden West、そのデータ、名前、イラストは Guerrilla と Sony Interactive Entertainment に帰属します。ファンによる非公式プロジェクトで、両社とは関係ありません。

## 画像

ゲームデータに専用アイコンがない13個の武器は、同じ種類とレアリティの別の武器のアイコンを使っています（例: Perimeter Tripcaster は Delver Tripcaster のアイコン）。防具の Oseram Artificer、Tenakth Reaver、Vindicator、High Marshal はゲームデータ内で見つかり（オブジェクト `[1:4322]`、`[1:2273]`、`[1:2274]`、`[1:1585]`）、アイコンと強化があります。
