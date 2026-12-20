# Gothic Remake VR 0.3.501 · インストールと更新

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md) · [Français](Install.fr.md) · [Italiano](Install.it.md) · [Português (Brasil)](Install.pt-BR.md) · [简体中文](Install.zh-CN.md) · **日本語**

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> セーブデータをバックアップしてください。読み込み時の変更点が **GothicVRBridge** のバージョンだけなら、**Continue anyway**（そのまま続行）で更新を維持できます。ほかの MOD が不足している場合は先に確認し、新しいスロットに保存してください。

[MOD の概要](README.ja.md) · [Quest の操作ガイド](Controls.ja.md)

## 0.3.500 から更新する場合

旧ランチャーの **Check for updates** を押します。新しいバージョンが表示されたら **Open release 0.3.501 on GitHub** を押し、開いたページの **Assets** から `GothicVR-0.3.501-Setup-Win64.zip` をダウンロードしてください。ボタンで開くのは配布ページまでです。更新には新しい ZIP 内の **Setup.exe** を使います。

セーブデータをバックアップして Gothic を完全に終了してください。0.3.500 で準備した追加アセットは今回も使えます。同じフォルダーを指定してインストールし、次回からは **0.3.501** のショートカットで起動します。

## ゲームとファイルの準備

1. Windows x64 に Steam 版 Gothic 1 Remake **Build106_CL176207** をインストールし、通常モードで一度起動して終了します。Steam ライブラリでゲームを右クリックし、「管理 → ローカルファイルを閲覧」で `G1R` が入っているフォルダーを開きます。インストーラーにはこの親フォルダーを指定します。
2. 配布ページから [GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501) をダウンロードし、書き込み可能な新しいフォルダーにすべて展開します。**Setup.exe**、**GothicVR.exe**、**AssetTools/**、各ガイドは元の配置のままにします。
3. **追加アセットを初めて用意する場合**は `AssetTools/Prepare-PlayerAssets.cmd` を実行し、自分のゲームの場所を指定します。必要なツールをダウンロードして検証した後、手元のゲームデータを読み込みます。最後に表示される出力先を控えます。標準は「ドキュメント」内の `GothicVR-0.3.501-Assets` です。顔や切り離せる部位のモデル、画材、手の接触音、風の修正などは後からセットアップを再実行して追加できます。

## インストールと起動

1. **Setup.exe** を起動し、上部で表示言語を選びます。ゲームの場所を確認し、用意したアセットがあれば **Optional assets folder** に出力先を指定して **Install** を押します。インストーラーは praydog 公式配布の UEVR を検証し、ゲームからリュート用の曲を 5 曲取り出します。追加の音声には手元に対応する音声ファイルが必要です。再インストール時もキャリブレーションとボタン設定は保持されます。
2. Quest を PC に接続し、左右のコントローラーを起動します。**VR runtime…** で PC の有効なプロバイダーを使う **OpenXR** か、**OpenVR (SteamVR)** を選び、保存します。OpenVR では先に SteamVR を起動してください。
3. **Play in VR** を押します。ゲームの MOD 一覧が表示されたら **GothicVRBridge** を有効にします。次回からは **GothicVR.exe** または 0.3.501 のショートカットを使います。
4. メインメニューで右スティックを押し込みます（**R3**）。**VR Settings → Play mode** で立位か座位を選び、**Auto-calibrate arms** で **A** を押して、正面を向いたまま両腕を肩の高さに約 1 秒広げます。セーブをロードし、初期設定の **2 · Acrobatics** では **Y** で左手のホイールを開き、上のバッグをグリップで選びます。所持品に右手を向けて右トリガーで選択し、**X** で戻ります。

ランタイムの選択は Gothic の次回起動時に反映され、再インストール後も保持されます。Windows のスタートメニューから選択画面を開き直せます。**Use existing UEVR selection** を選ぶと UEVR 側の設定が使われます。

## 困ったときは

- UEVR のダウンロードに失敗したら、[UEVR 公式 nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d) の `uevr.zip` を展開せず **Setup.exe** と同じ場所に置き、もう一度 **Install** を押します。ファイルの SHA-256 はインストーラーが照合します。
- 音だけ聞こえる場合は、ヘッドセットの接続、選択したランタイム、OpenXR プロバイダーまたは SteamVR の状態を確認し、ランチャーから起動し直します。ファイルや左右の目の影に問題があれば、Gothic を完全に終了してセットアップを再実行します。
- [操作ガイド](Controls.ja.md)に操作方法の切り替え、視点の調整、所持品カーソルの復旧手順があります。

Anunnak & Codex
