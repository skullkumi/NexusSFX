# NexusSFX V1.2

NexusSFX is a modular screen-space effect shader for Unity's Built-in Render Pipeline and VRChat PC.
It uses Shader Core's `.scshader` workflow and ships with four target-scoped effect modules.

- Shader menu: **NexusSFX > Off / Shared / Per Object**
- Unity: **2022.3**
- Render pipeline: **Built-in Render Pipeline**
- Platform: **VRChat PC** (Quest/Android is not supported)
- License: **MIT License**

日本語の導入手順を先に、English instructionsを後半に掲載しています。

## 重要 / Important

VPM、UnityPackage、ZIPのうち、**導入方式は必ず1つだけ選んでください**。
複数方式を同じUnityプロジェクトへ重複導入しないでください。

NexusSFX requires **Shader Core 0.1.9 or newer**. Shader Core is installed separately and is not bundled with NexusSFX.
NonToon is not required.

## 日本語

### 推奨: VCC / VPMで導入

1. 次のVPMリポジトリをVCCへ追加します。  
   `https://skullkumi.github.io/vpm-repos/vpm.json`
2. VCCで対象プロジェクトの **Manage Project** を開きます。
3. **NexusSFX V1.2** を追加します。
4. 依存関係として表示される **Shader Core 0.1.9以降** も追加します。

VCCワンクリック追加リンク:  
`vcc://vpm/addRepo?url=https%3A%2F%2Fskullkumi.github.io%2Fvpm-repos%2Fvpm.json`

### UnityPackageで導入

1. VCC/VPMからShader Core 0.1.9以降を先に導入します。
2. `NexusSFX_V1.2.unitypackage` をUnityへインポートします。
3. すでにVPM版またはZIP版が入っている場合はインポートしないでください。

### ZIPで導入

1. VCC/VPMからShader Core 0.1.9以降を先に導入します。
2. `NexusSFX_V1.2.zip` を展開します。
3. 展開したパッケージをプロジェクトの `Packages` フォルダーへ配置するか、Unity Package Managerからローカルパッケージとして追加します。
4. すでにVPM版またはUnityPackage版が入っている場合は追加しないでください。

### 基本的な使い方

1. Projectウィンドウで **Assets > Create > NexusSFX Material** を選択します。
2. 作成したマテリアルを画面効果に使うメッシュまたはParticle System Rendererへ設定します。
3. マテリアル上部の **Select Modules** から機能カテゴリを選び、**Apply** を押します。
4. 各Effectの **Enable** を有効にして調整します。
5. 並び順を調整する場合は **Show Effect Order** を有効にします。**Effect Order** は同じ処理ステージ内で、小さい値から先に実行されます。

### V1.1からの更新

- 既存マテリアルはUnityのGUID参照を維持するため、そのまま利用できます。
- `Shader.Find` などで旧シェーダー名を直接参照しているスクリプトは、`NexusSFX/Off`、`NexusSFX/Shared`、`NexusSFX/Per Object` のいずれかへ更新してください。
- VPM、UnityPackage、ZIPのいずれの場合も、旧版と重複させず上書き更新してください。

### Grab Mode

- **Off**: GrabPassを行わず、画面効果を表示しません。
- **Shared**: NexusSFX間で名前付きGrabPassを共有します。通常はこちらを推奨します。
- **Per Object**: Rendererごとに直前の画面を取得します。描画順を正確に制御できますが高負荷です。

### 標準モジュール

- **Transform**: Zoom、Gravitational Lens、Girlscam、Rotation、Flip、Shake、Pixelation、Distortion
- **Optics**: Directional/Star/Circle/Radial Blur、Chromatic Aberration、Neon Edge
- **Color**: HSV Selection/Transform、ACES、Color Correction、Posterization、Dithering
- **Composite**: Glitch、Mask、Overlay、Static Noise、VR-safe Vignette

### パフォーマンスと安全上の注意

- VRではBlurやChromatic Aberrationのサンプル数を高くしすぎないでください。
- **Shared** は通常、**Per Object** より画面コピー回数を減らせます。
- 強い点滅、Glitch、Shake、Chromatic Aberrationは体調へ影響する可能性があります。利用者が無効化できる設定を推奨します。
- Mirror表示はデフォルトで無効です。
- Quest/Android向けには使用できません。

### 検証

Unityメニューの **Tools > NexusSFX > Validate Installation** でシェーダーを検証できます。  
**Tools > NexusSFX > Validate GrabPass Rendering** ではShared/Per ObjectのGrabPass描画を確認できます。

## English

### Recommended: install with VCC / VPM

1. Add this repository to VCC:  
   `https://skullkumi.github.io/vpm-repos/vpm.json`
2. Open **Manage Project** for your project.
3. Add **NexusSFX V1.2**.
4. Add **Shader Core 0.1.9 or newer** when shown as a dependency.

One-click VCC link:  
`vcc://vpm/addRepo?url=https%3A%2F%2Fskullkumi.github.io%2Fvpm-repos%2Fvpm.json`

### UnityPackage installation

1. Install Shader Core 0.1.9 or newer through VCC/VPM first.
2. Import `NexusSFX_V1.2.unitypackage`.
3. Do not import it if the VPM or ZIP version is already installed.

### ZIP installation

1. Install Shader Core 0.1.9 or newer through VCC/VPM first.
2. Extract `NexusSFX_V1.2.zip`.
3. Place the package in the project's `Packages` directory or add it as a local package in Unity Package Manager.
4. Do not add it if the VPM or UnityPackage version is already installed.

### Usage

Create a material with **Assets > Create > NexusSFX Material**, assign it to a renderer, choose modules with **Select Modules**, and enable the effects you need. Enable **Show Effect Order** when you need ordering controls; lower **Effect Order** values run first within each compatible processing stage.

### Updating from V1.1

Existing materials keep working because Unity retains their GUID references. Scripts that call `Shader.Find` with an old shader name must use `NexusSFX/Off`, `NexusSFX/Shared`, or `NexusSFX/Per Object`. Replace the previous installation instead of keeping multiple installation methods or versions in one project.

### Performance and comfort

High blur/chromatic sample counts are expensive in VR. Strong flashing, glitch, shake, and chromatic effects may cause discomfort; provide users with a way to disable them. Shared Grab mode is recommended for normal use.

## License and attribution

NexusSFX is released under the MIT License. Commercial use, modification, redistribution, and sale are permitted provided that the copyright and license notice are preserved.

The default effects included with NexusSFX were created with reference to, and include adaptations or reimplementations of ideas from, [Leviant's ScreenSpace Ubershader](https://github.com/Leviant/ScreenSpace_Ubershader).

NonToon and Shader Core were referenced when designing NexusSFX's modular structure and editor workflow. NonToon is not a dependency. Shader Core is a required external dependency installed separately; source code and assets from these projects are not bundled with NexusSFX.

See [ThirdPartyNotices.md](ThirdPartyNotices.md) for full notices.

## Support

- Source and issues: https://github.com/skullkumi/NexusSFX
- BOOTH: https://kumiiiiiv.booth.pm/items/8621443
- Author: kumiiiiiV (頭蓋骨クミ#7230)

This software is provided without warranty. This licensing summary is informational; the included license texts control.
