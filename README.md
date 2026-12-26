# ScaleBar.jl

[![Stable](https://img.shields.io/badge/docs-stable-blue.svg)](https://LidkeLab.github.io/ScaleBar.jl/stable/)
[![Dev](https://img.shields.io/badge/docs-dev-blue.svg)](https://LidkeLab.github.io/ScaleBar.jl/dev/)
[![Build Status](https://github.com/LidkeLab/ScaleBar.jl/actions/workflows/CI.yml/badge.svg?branch=main)](https://github.com/LidkeLab/ScaleBar.jl/actions/workflows/CI.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/LidkeLab/ScaleBar.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/LidkeLab/ScaleBar.jl)

A Julia package for adding scale bars to images, particularly useful for scientific and microscopy applications.

## Features

- **Physical Scale Bars**: Add scale bars with proper physical dimensions (μm, nm, etc.)
- **Pixel-based Scale Bars**: Add scale bars with exact pixel dimensions
- **Flexible Positioning**: Place scale bars at any corner using CairoMakie-style position symbols
- **Smart Defaults**: Automatically calculates sensible scale bar dimensions based on image size
- **In-place and Non-destructive**: Choose between modifying images or creating new copies

## Installation

```julia
using Pkg
Pkg.add("ScaleBar")
```

ScaleBar depends only on Colors. The examples below build images with `RGB` and `Gray` from Colors, so add it
with `Pkg.add("Colors")`. To load and save image files, add FileIO and an image I/O backend (or Images) yourself:
since 0.1.1, ScaleBar no longer installs Images.

## Quick Examples

### Adding a Scale Bar with Physical Units

```julia
using Colors, ScaleBar

# Create a test image with gray background for better visibility
img = RGB.(fill(0.5, 512, 512))

# Non-destructive with auto-calculated length
result = scalebar(img, 0.1; units="μm")
img_with_bar1 = result.image
physical_length = result.physical_length  # Get the physical length that was drawn
pixel_length = result.pixel_length        # Get the length in pixels

# Non-destructive with explicit length
result = scalebar(img, 0.1; physical_length=10, units="μm")
img_with_bar2 = result.image
# Or use destructuring
(; image, physical_length, pixel_length, units) = result

# In-place with required length
scalebar!(img, 0.1, 10; units="μm")
```

### Adding a Scale Bar with Pixel Dimensions

```julia
using Colors, ScaleBar

# Create a test image with gray background for better visibility
img = RGB.(fill(0.5, 512, 512))

# In-place with required length
scalebar!(img, 50)

# Non-destructive with auto-calculated length
result = scalebar(img)
img_with_bar1 = result.image
pixel_length = result.pixel_length  # Get the length in pixels that was used

# Non-destructive with explicit length
result = scalebar(img; length=50)
img_with_bar2 = result.image
# Or use destructuring
(; image, pixel_length) = result
```

## API Reference

ScaleBar.jl provides a clean, unified API with two main functions:

- `scalebar!`: Modifies the image in-place (length required)
- `scalebar`: Creates a new image with the scale bar and returns a named tuple containing the image and scale bar information (length optional)

Each function has two methods:

### Working with Physical Units

```julia
# In-place version (length is required)
scalebar!(img, pixel_size, physical_length; 
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white, 
    units="")

# Non-mutating version (length is optional)
# Auto-calculated length - returns a named tuple with image and scale bar info
scalebar(img, pixel_size; 
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white, 
    units="")
# Returns (image, physical_length, pixel_length, units)

# Explicit length - returns a named tuple with image and scale bar info
scalebar(img, pixel_size; 
    physical_length=10,
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white, 
    units="")
# Returns (image, physical_length, pixel_length, units)
```

**Parameters**:
- `img`: Input image (AbstractArray)
- `pixel_size`: Size of each pixel in physical units (e.g., 0.1 for 0.1μm per pixel)
- `physical_length`: Length of the scale bar in physical units (required for in-place version)

**Keyword Arguments**:
- `position`: Position of the scale bar (`:tl`, `:tr`, `:bl`, `:br`), default: `:br`
- `physical_length`: Length of the scale bar in physical units (optional for non-destructive version)
- `width`: Width of the scale bar in pixels, default: auto-calculated
- `padding`: Padding from the edge of the image in pixels, default: 10
- `color`: Color of the scale bar (`:white` or `:black`), default: `:white`
- `units`: Name of the unit of `pixel_size` and `physical_length` (e.g., "nm", "μm"), returned with the result, default: "". Both lengths must be in this unit: nothing is converted, and no text is drawn on the image

### Working with Pixel Dimensions

```julia
# In-place version (length is required)
scalebar!(img, length; 
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white)

# Non-mutating version (length is optional)
# Auto-calculated length - returns a named tuple with image and scale bar info
scalebar(img; 
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white)
# Returns (image, pixel_length)

# Explicit length - returns a named tuple with image and scale bar info
scalebar(img; 
    length=50,
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white)
# Returns (image, pixel_length)
```

**Parameters**:
- `img`: Input image (AbstractArray)
- `length`: Length of the scale bar in pixels (required for in-place version)

**Keyword Arguments**:
- `position`: Position of the scale bar (`:tl`, `:tr`, `:bl`, `:br`), default: `:br`
- `length`: Length of the scale bar in pixels (optional for non-destructive version)
- `width`: Width of the scale bar in pixels, default: auto-calculated
- `padding`: Padding from the edge of the image in pixels, default: 10
- `color`: Color of the scale bar (`:white` or `:black`), default: `:white`

## Notes and Best Practices

1. For `scalebar!` functions, you must always specify the scale bar length explicitly
2. For `scalebar` functions, you can either let the length be auto-calculated or specify it explicitly
3. The non-mutating `scalebar` function returns a named tuple with:
   - `image`: The new image with the scale bar added
   - `physical_length`: The physical length of the bar that was drawn (for physical units version)
   - `pixel_length`: The length of the bar that was drawn, in pixels
   - `units`: The units of the physical length (for physical units version)
4. The bar is drawn in whole pixels, so its physical length can differ from the one asked for: 1 μm at 0.65 μm per pixel is drawn as 2 pixels, 1.3 μm. Label the bar with the `physical_length` that is returned. A difference of more than 5% gives a warning
5. A bar too long for the image is cut at the image edge, with a warning; the lengths returned are then those of the bar that was drawn
6. You can use destructuring to extract the fields you need: `(; image, physical_length) = scalebar(...)`
7. Auto-calculated lengths are ~10% of the image width: in physical units the whole pixels nearest to a one-digit length, in pixels a multiple of 5. In pixels, an image of 25 pixels or fewer across needs an explicit `length`
8. In an array of numbers from 0 to 1, white is 1 and black is 0. In any other array of numbers, white is the largest finite value and black the smallest; if it holds one value only, white is at least 1 and black at most 0. In images of gray or color pixels they are full white and full black
9. Choose contrasting colors for better visibility (white on dark backgrounds, black on light)

