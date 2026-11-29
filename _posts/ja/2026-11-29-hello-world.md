---
title: "はじめまして：縮約モデルに「信頼性」が必要な理由"
description: >-
  このブログの最初の記事です。数式、コード、図、引用など、記事で使える要素を簡単に紹介します。
tags: [モデル縮約, お知らせ]
math: true          # この記事で LaTeX の数式を表示する
image: assets/img/streaming_opinf_uslice.jpg   # 任意：記事の先頭とトップページに表示
image_alt: 乱流チャネル流に対する Streaming OpInf の再構成結果
image_caption: Streaming OpInf による予測と元の乱流チャネル流の比較。
---

ブログへようこそ！ここでは、モデル縮約、数値線形代数、ソフトウェア、ときどき研究ツールのちょっとしたコツ、そして日々のことについて、少し長めの文章を書いていきます。
この最初の記事は**テンプレート**も兼ねています。`_posts/ja/2026-11-29-hello-world.md` を開くと、以下の各要素の書き方がわかります。

<!--more-->

## なぜ「信頼できる」サロゲートモデルなのか

縮約モデル（ROM）は、大規模な系 $\dot{\mathbf{x}} = \mathbf{f}(\mathbf{x})$（$\mathbf{x} \in \mathbb{R}^n$）を、$r \ll n$ 次元の小さな系で置き換えます。オペレータ推論（Operator Inference）では、スナップショットと時間微分のデータから、次のような二次の縮約モデルを直接学習します。

$$
\dot{\hat{\mathbf{x}}} = \hat{\mathbf{A}}\hat{\mathbf{x}} + \hat{\mathbf{H}}\left(\hat{\mathbf{x}} \otimes \hat{\mathbf{x}}\right) + \hat{\mathbf{c}}.
$$

こうした ROM によってモデルの評価・予測が高速になり、元の高次元の系では不可能だった多数回評価の計算が可能になります。
しかし同時に、学習データの範囲外で使ったときにもサロゲートモデルが*安定*で、物理的に整合していることを保証しなければなりません。そうでなければ、長い時間区間や特定の初期条件で計算したときに発散してしまうかもしれないモデルになってしまいます。

> 発散する高速なモデルは、モデルではなく負債である。

## コードブロック

コードは自動でハイライトされます。3つのバッククォートの後に言語名を書くだけです。

```julia
using LinearAlgebra

# Proper orthogonal decomposition via the thin SVD
function pod_basis(X::AbstractMatrix, r::Int)
    U, S, _ = svd(X)
    return U[:, 1:r], S
end
```

## 図

画像は `assets/img/blog/` に置き、キャプション付きで挿入します。

{% include figure.html src="assets/img/lyapinf_pendulum.png" alt="振り子の安定領域の推定" caption="図1. データ駆動で推定した振り子の安定領域。" width="70%" %}

今回はここまでです。続きはまた近いうちに！
