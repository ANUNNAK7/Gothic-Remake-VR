# Gothic Remake VR 0.3.501 · プレイヤーガイド

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md) · [Français](README.fr.md) · [Italiano](README.it.md) · [Português (Brasil)](README.pt-BR.md) · [简体中文](README.zh-CN.md) · **日本語**

**[Windows 版をダウンロード](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)** · [ソースコード](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Source.zip) · [Discord](https://discord.gg/gy4ZkfgCB) · [YouTube](https://www.youtube.com/@nibiruplanet/videos)

[インストールと更新](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Install.ja.md) · [Quest の操作ガイド](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.ja.md)

**Gothic Remake VR** は Steam 版 Gothic 1 Remake を立っても座っても遊べる、非公式の PC VR 用 MOD です。自分の腕を動かすと、主人公の手、肘、袖、影が連動します。Quest 3 と Touch Plus を PC に接続し、OpenXR または OpenVR（SteamVR）でプレイできます。

## 初めてコロニーに入るとき

1. Windows x64 と Steam 版 **Build106_CL176207** を用意します。ゲームを一度通常起動して終了し、セーブデータをバックアップします。[配布ページ](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) から **GothicVR-0.3.501-Setup-Win64.zip** をダウンロードし、すべて展開します。0.3.500 のランチャーでは **Check for updates** を押し、新バージョンのボタンで配布ページを開けます。
2. 追加モデルや接触音などを使う場合は、手元のゲームに対して `AssetTools/Prepare-PlayerAssets.cmd` を実行します。0.3.500 で準備したフォルダーも再利用できます。**Setup.exe** でゲームと追加アセットの場所を指定して **Install** を押します。
3. ヘッドセットと両手のコントローラーを接続し、**VR runtime…** で実行環境を選び、**Play in VR** を押します。MOD 一覧が出たら **GothicVRBridge** を有効にします。次回は **GothicVR.exe** か 0.3.501 のショートカットで起動できます。
4. メインメニューで右スティックを押し込みます（**R3**）。**VR Settings** で立位か座位を選び、**Auto-calibrate arms** で **A** を押します。正面を向き、肩の高さで両腕を左右に約 1 秒広げます。座位で床の物を取るには、右スティックを下に倒してしゃがみます。

**0.3.501** · **B** と **Y** のホイールを開いたり切り替えたりしても、歩き・走り・ダッシュが途切れなくなりました。

## 操作方法とゲームの仕組み

- **手元のメニューと武器**　初期設定の **2 · Acrobatics** では、**Y** で左手のホイールが開きます。空いている手を上のバッグ、右下のポーズメニュー、左下の紙の地図のいずれかに近づけてグリップを握ります。**B** は右手の武器とアイテム用です。探索中は **X** で武器を抜いたりしまったりします。メニューでは **X** で戻ります。従来の操作は **VR Settings → Control scheme → 1 · Classic** にあります。
- **移動とローリング**　左スティックを浅く倒して歩き、深く倒して走ります。同じ方向へ 0.36 秒以内に 2 回倒し切るとダッシュします。途中で中央に戻し、2 回目は倒したままにします。ゲーム内でアクロバットを教わったら、方向を指定し、左のグリップを 0.30 秒以内に 2 回握ると、その方向へ転がれます。グリップは途中で完全に離します。カメラの回転は個別にオフにできます。
- **拾った後の移動と食事**　拾う、戦利品を取る、宝箱を閉じるといった動作の後もスティックを倒したままで移動を再開できます。拾った食べ物は口に運ぶと一度だけ消費します。ソーセージやニンジンを最初にかじるときの引っかかりと腕の向きを改善しました。
- **剣と弓**　敵は構える前でも剣で攻撃を受けて反撃できます。剣を引き、次の一撃でがら空きの脇腹や脚を狙いましょう。自分の剣を振って相手の攻撃を受け流すこともできます。歩きながら矢を抜き、弦を引けます。狙いを変えると肩が両手に追従し、右肘と袖の動きが安定します。

## 物に触れ、道具を使う

右手で所持品を指し、右トリガーで選びます。**A** で使用、**B** で捨てられる物を 1 個落とします。地面の物はグリップでつかんで投げたり、胸や肩で手を離して収納したりできます。名前が赤い物は他人の所有物です。手に取っただけで盗みを見とがめられることがあります。

両手で崖を登り、水をかいて泳ぎ、クロスボウにボルトを装填し、手から魔法を放てます。地図に印や線を描き、ページをめくり、イーゼルでは筆やスポンジで絵を描けます。鍋をかき混ぜたり、錬金術を使ったり、リュートを弾いたりするときの詳しい手順は[操作ガイド](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.ja.md)をご覧ください。

## 画面と設定

メインメニューかポーズ中に **R3** で目の高さ、正面方向、胴体が頭の向きに追従する角度（初期値 30°）、FPS 表示を調整できます。画質設定は **Game settings**、**Optimizer**、**Optimizer + DLSS 58%**、**Optimizer + DLSS 50%**、**VD / OFXR · 45 FPS** です。58% と 50% の設定には固定解像度と DLSS が必要です。SteamVR の解像度と Cheeky は別に設定します。映像が出ない場合は [接続とインストール](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Install.ja.md) を確認してください。

ガイドは 10 言語に対応しています。MOD のメニューにはゲームの表示言語に応じて英語、ロシア語、ドイツ語、ポーランド語、スペイン語のいずれかが使われます。音声言語は独立しています。このガイドでは英語の項目名を併記しています。

**Anunnak & Codex** 制作のファン MOD です。独自コードは MIT ライセンスです。配布ページには対応するソースコードとサードパーティーに関する表記があります。[UEVR](https://github.com/praydog/UEVR)

![Facing an opponent with a sword on a forest road](https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/01-Melee.png)

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png" width="49%" alt="Casting a blue spell from the palm of the hand" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png" width="49%" alt="Playing the lute in camp" /></a>
</p>

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png" width="49%" alt="Drawing a bow on a wooden bridge at night" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png" width="49%" alt="The gates of the Old Camp" /></a>
</p>

[MIT](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/COPYING) · [Third-party notices](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/THIRD_PARTY.md) · [Development](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/DEVELOPMENT.md)

Anunnak & Codex
