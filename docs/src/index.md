# ScaleBar.jl

The ScaleBar package is a tool for adding scale bars to images, particularly useful for scientific and microscopy applications. It provides a simple, consistent API for adding scale bars with customizable positions, sizes, and colors.

## Overview

Scale bars are essential for providing spatial context in scientific images, especially in microscopy where the actual size of objects isn't immediately apparent. ScaleBar.jl makes it easy to add professional-looking scale bars to your images.

Key features:
- Add scale bars with physical units (μm, nm, etc.) based on pixel size
- Add scale bars with specific pixel dimensions
- Position scale bars in any corner of the image
- Customize size, color, and padding
- Both in-place and non-destructive operations

## Basic Usage

### Physical Scale Bars

To add a scale bar based on physical units:

```julia
using Colors, ScaleBar

# Create a test image with gray background for better visibility
img = RGB.(fill(0.5, 512, 512))

# Add a scale bar representing 10μm (assuming 0.1μm per pixel)
scalebar!(img, 0.1, 10; units="μm")
```

### Pixel-Based Scale Bars

To add a scale bar with pixel dimensions:

```julia
using Colors, ScaleBar

# Create a test image with gray background for better visibility
img = RGB.(fill(0.5, 512, 512))

# Add a 50-pixel scale bar
scalebar!(img, 50)
```

## Different Image Types

ScaleBar.jl works with various image types:

### RGB Images

```julia
# RGB image with gray background
img_rgb = RGB.(fill(0.5, 512, 512))
scalebar!(img_rgb, 0.1, 10; units="μm")
```

### Grayscale Images

```julia
# Grayscale image
img_gray = Gray.(fill(0.5, 512, 512))
scalebar!(img_gray, 0.1, 10; units="μm")
```

### Arrays of Numbers

In an array of numbers from 0 to 1, a white bar is 1 and a black bar is 0. In any other array of numbers, a white bar takes the largest finite value and a black bar the smallest, so the bar is the brightest or darkest part of the image. If such an array holds one value only, white is at least 1 and black at most 0.

```julia
# Float64 array with values between 0 and 100
img_float = rand(512, 512) * 100.0
scalebar!(img_float, 0.1, 10; units="μm")
# The bar has the value maximum(img_float)
# When saving to images, normalize to [0,1] range (e.g., img_float ./= maximum(img_float))
```

## Positioning

You can position the scale bar at any of the four corners of the image using CairoMakie-style positioning symbols:

```julia
# Top left
scalebar!(img, 50; position=:tl)

# Top right
scalebar!(img, 50; position=:tr)

# Bottom left
scalebar!(img, 50; position=:bl)

# Bottom right (default)
scalebar!(img, 50; position=:br)
```

## Non-destructive Scale Bar Addition

The non-mutating `scalebar` function returns more than just the image - it provides a named tuple with information about the scale bar:

```julia
# With physical units
result = scalebar(img, 0.1; units="μm")
img_with_bar = result.image                 # The new image with a scale bar
physical_length = result.physical_length    # The physical length of the bar that was drawn
pixel_length = result.pixel_length          # The length in pixels
units = result.units                        # The units given

# With pixel dimensions
result = scalebar(img; length=50)
img_with_bar = result.image                 # The new image with a scale bar
pixel_length = result.pixel_length          # The length of the scale bar in pixels

# You can also use destructuring syntax
(; image, physical_length, pixel_length, units) = scalebar(img, 0.1; units="μm")
```

The bar is drawn in whole pixels, so its physical length can differ from the one asked for: 1 μm at 0.65 μm per pixel is drawn as 2 pixels, 1.3 μm. The lengths returned are those of the bar that was drawn, so use them to label it. A difference of more than 5% gives a warning. A bar too long for the image is cut at the image edge, also with a warning.

`units` names the unit of the pixel size and the physical length and is returned with the result. Nothing is converted, and no text is drawn on the image.

## API Documentation

For a comprehensive overview of the API, use the help mode on `api_overview`:

```julia
?ScaleBar.api_overview
```

Or access the complete API documentation programmatically:

```julia
docs = ScaleBar.api_overview()
```

## API Reference

```@docs
scalebar!
scalebar
```