---
title: "Hello, world: why reduced-order models need to be trustworthy"
description: >-
  A first post on this blog, and a short tour of what a post can contain:
  math, code, figures, and quotes.
tags: [model reduction, meta]
math: true          # turn on LaTeX rendering for this post
image: assets/img/streaming_opinf_uslice.jpg   # optional: shown at the top and on the home page
image_alt: Streaming OpInf reconstruction of a turbulent channel flow
image_caption: Streaming OpInf predictions vs. the original turbulent channel flow.
---

Welcome to my blog! I'll use this space for longer-form notes on model reduction,
numerical linear algebra, software, the occasional research-tooling tip, and general life stuff.
This first post serves as a **template**: open `_posts/2026-11-29-hello-world.md` to see how each
element below is written.

<!--more-->

## Why "trustworthy" surrogates?

A reduced-order model (ROM) replaces a large system $\dot{\mathbf{x}} = \mathbf{f}(\mathbf{x})$,
with $\mathbf{x} \in \mathbb{R}^n$, by a small one in $r \ll n$ dimensions. With
Operator Inference, we learn a quadratic reduced model directly from the snapshot and time-derivative
data:

$$
\dot{\hat{\mathbf{x}}} = \hat{\mathbf{A}}\hat{\mathbf{x}} + \hat{\mathbf{H}}\left(\hat{\mathbf{x}} \otimes \hat{\mathbf{x}}\right) + \hat{\mathbf{c}}.
$$

These ROMs allow faster evaluation/predictions of the models, enabling many-query computations
that would otherwise not be possible for the original high-dimensional system. 
But w also have to make sure the surrogate stays *stable* and
physically consistent when it is used outside its training data. Or else we have a model
that potentially can blow up when run for a long time horizon or for certain initial conditions.

> A fast model that blows up is not a model, it's a liability.

## Code blocks

Code is highlighted automatically. Just name the language after the three backticks:

```julia
using LinearAlgebra

# Proper orthogonal decomposition via the thin SVD
function pod_basis(X::AbstractMatrix, r::Int)
    U, S, _ = svd(X)
    return U[:, 1:r], S
end
```

## Figures

Put images in `assets/img/blog/` and include them with a caption:

{% include figure.html src="assets/img/lyapinf_pendulum.png" alt="Estimated stability region for a pendulum" caption="Figure 1. A data-driven estimate of a pendulum's stability region." width="70%" %}

That's it for now. More soon!
