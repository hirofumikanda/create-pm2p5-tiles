# PM2.5タイル生成パイプライン

CAMSからPM2.5(微小粒子状物質2.5μm)予測データをダウンロードし、Webマッピング可視化用のterrainRGBエンコードPMTilesに変換するパイプラインです。

## 概要

このプロジェクトは、Copernicus Atmosphere Monitoring Service (CAMS)の大気質予測データを取得し、Webマップで利用可能なタイル形式に変換する3段階のパイプラインを提供します。

### 処理フロー

```
CAMSからNetCDFをダウンロード
  ↓
GeoTIFFに変換(EPSG:4326 → EPSG:3857)
  ↓
terrainRGBエンコード & PMTiles作成
```

## 必要な環境

### 必須ツール
- **Docker**: GDAL処理とrio-rgbify用
- **Python 3**: CAMSデータダウンロード用
  - `cdsapi` パッケージ
- **mb-util**: MBTiles作成用(ローカルインストール)
- **pmtiles**: PMTiles変換用(ローカルインストール)

### CAMS API認証
CAMSデータをダウンロードするには、CDS APIの認証情報が必要です:

1. [CDS](https://ads.atmosphere.copernicus.eu/)でアカウント登録
2. [API key](https://ads.atmosphere.copernicus.eu/how-to-api)を取得
3. `~/.cdsapirc`を作成:
```
url: https://ads.atmosphere.copernicus.eu/api
key: {API-KEY}
```

## インストール

```bash
# Python依存関係
pip install cdsapi

# mb-util
pipx install git+https://github.com/mapbox/mbutil.git

# pmtiles（以下からCLIをダウンロード）
https://github.com/protomaps/go-pmtiles/releases
```

## 使い方

### 基本的な使い方

```bash
# 全パイプラインを実行(昨日のデータ、全24時間)
./run-pipeline.sh

# 特定の日付を指定
./run-pipeline.sh 2025-11-29 0 23

# 特定の時間範囲のみ
./run-pipeline.sh 2025-11-29 0 5
```

### 個別ステージの実行

```bash
# ステップ1: データダウンロード
./01_download.sh 2025-11-29 0 23

# ステップ2: GeoTIFF変換
./02_convert-to-geotiff.sh 2025-11-29 0 23

# ステップ3: タイル作成
./03_create-terrainrgb-tiles.sh 2025-11-29 0 23
```

## 出力ファイル

処理パイプラインは以下のディレクトリに出力を生成します:

- `cams_forecast_YYYYMMDD.nc`: 元のNetCDFデータ
- `tif/`: 中間GeoTIFFファイル
- `tif_3857/`: Web Mercator投影のGeoTIFF
- `tif_3857_terrainrgb/`: terrainRGBエンコード済みGeoTIFF
- `terrainrgb/`: 最終的なPMTilesファイル(配信用)

### PMTilesの仕様
- **フォーマット**: terrainRGBエンコード
- **投影**: EPSG:3857 (Web Mercator)
- **ズームレベル**: 0-4
- **エンコーディング**: `value = (R * 256² + G * 256 + B) * 0.1 - 10000`
- **単位**: μg/m³ (マイクログラム/立方メートル)

## データ変換の詳細

### 重要な変換処理

1. **単位変換**: CAMS生データはkg/m³なので、1e9倍してμg/m³に変換
2. **経度の再センタリング**: CAMSデータは0～360°の経度を使用するため、-180～180°に再センタリング
3. **投影変換**: EPSG:4326からEPSG:3857 (Web Mercator)に再投影
4. **terrainRGBエンコード**: 浮動小数点値をRGB値にエンコード(base: -10000, interval: 0.1)

### ファイル命名規則
- 日付: `YYYYMMDD`形式(例: `20251129`)
- 時間: `tHH`形式、ゼロパディング(例: `t00`, `t23`)
- 投影: `_3857`サフィックス(Web Mercator)
- 単位: `_ugm3`サフィックス(μg/m³)

## ライセンス

このプロジェクトはMITライセンスの下で公開されています。

## データソース

- **CAMS**: Copernicus Atmosphere Monitoring Service
- **データセット**: `cams-global-atmospheric-composition-forecasts`
- **変数**: `particulate_matter_2.5um`

データの使用には[データセットページ](https://ads.atmosphere.copernicus.eu/datasets/cams-global-atmospheric-composition-forecasts?tab=overview)を確認ください。
