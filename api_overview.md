# ScaleBar.jl API Overview

ScaleBar.jl is a Julia package for adding scale bars to images, particularly useful for scientific and microscopy applications.

## Key Concepts

- **Scale Bar**: A visual indicator showing the physical or pixel dimensions in an image
- **Physical Units**: Real-world measurements (μm, nm, etc.) that pixels represent
- **Positioning**: Where the scale bar appears in the image (top-left, bottom-right, etc.)
- **In-place vs. Non-destructive**: Choose between modifying the original image or creating a new copy

## Essential Functions

ScaleBar.jl provides a clean, unified API with two main functions:

### `scalebar!` - In-place Scale Bar Addition

Adds a scale bar directly to the input image, modifying it. Length must be explicitly specified.

```julia
# With physical units
scalebar!(img, pixel_size, physical_length; 
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white, 
    units="")

# With pixel dimensions
scalebar!(img, length; 
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white)
```

### `scalebar` - Non-destructive Scale Bar Addition

Creates a new image with the scale bar added and returns information about the scale bar. Length can be auto-calculated or explicitly specified. Returns a named tuple containing the image and details about the scale bar.

```julia
# With physical units
# Auto-calculated length
result1 = scalebar(img, pixel_size; 
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white, 
    units="")
img_with_bar1 = result1.image
auto_physical_length = result1.physical_length
auto_pixel_length = result1.pixel_length
units = result1.units

# Explicit length
result2 = scalebar(img, pixel_size; 
    physical_length=10,
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white, 
    units="")
img_with_bar2 = result2.image
# Can also use destructuring syntax
(; image, physical_length, pixel_length) = result2

# With pixel dimensions
# Auto-calculated length
result3 = scalebar(img; 
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white)
img_with_bar3 = result3.image
auto_pixel_length = result3.pixel_length

# Explicit length
result4 = scalebar(img; 
    length=50,
    position=:br, 
    width=nothing, 
    padding=10, 
    color=:white)
img_with_bar4 = result4.image
# Can also use destructuring syntax
(; image, pixel_length) = result4
```

## Parameters

### Common Parameters

- `img`: Input image (Any `AbstractArray` type, including RGB or grayscale images)
- `position`: Position of the scale bar (`:tl`, `:tr`, `:bl`, `:br`), default: `:br` (bottom-right)
- `width`: Width of the scale bar in pixels, default: auto-calculated (20% of length, odd, at least 3)
- `padding`: Padding from the edge of the image in pixels, default: 10
- `color`: Color of the scale bar (`:white` or `:black`), default: `:white`. In an array of numbers from 0 to 1 these are 1 and 0, in any other array of numbers its largest and smallest finite value

### Physical Units Method Parameters

For `scalebar!` (in-place):
- `pixel_size`: Size of each pixel in physical units (e.g., 0.1 for 0.1μm per pixel) - required
- `physical_length`: Length of the scale bar in physical units - required
- `units`: Name of the unit of `pixel_size` and `physical_length` (e.g., "nm", "μm"), used in warnings, default: "". Nothing is converted

For `scalebar` (non-destructive):
- `pixel_size`: Size of each pixel in physical units (e.g., 0.1 for 0.1μm per pixel) - required
- `physical_length`: Length of the scale bar in physical units - optional, auto-calculated if not provided
- `units`: Name of the unit of `pixel_size` and `physical_length` (e.g., "nm", "μm"), returned with the result, default: "". Nothing is converted, and no text is drawn on the image

### Pixel Dimensions Method Parameters

For `scalebar!` (in-place):
- `length`: Length of the scale bar in pixels - required

For `scalebar` (non-destructive):
- `length`: Length of the scale bar in pixels - optional, auto-calculated if not provided. An image of 25 pixels or fewer across needs a length

## Return Values

The non-mutating `scalebar` function returns a named tuple with the following fields:

For physical units version:
```julia
(; image, physical_length, pixel_length, units) = scalebar(img, pixel_size)
```

- `image`: A new image with the scale bar added
- `physical_length`: The physical length of the bar that was drawn
- `pixel_length`: The length of the bar that was drawn, in pixels
- `units`: The units of the physical length

For pixel dimensions version:
```julia
(; image, pixel_length) = scalebar(img)
```

- `image`: A new image with the scale bar added
- `pixel_length`: The length of the bar that was drawn, in pixels

The bar is drawn to the nearest whole pixel, so `physical_length` can differ from the length asked for: 1 μm at 0.65 μm per pixel is drawn as 2 pixels and returned as 1.3. A difference of more than 5% gives a warning, from `scalebar!` too, which returns nothing. A bar too long for the image is cut at the image edge, with a warning; the lengths returned are then those of the bar that was drawn.

## Automatic Dimension Calculations

When dimensions are not explicitly provided, ScaleBar.jl uses smart defaults:

- **Auto Bar Length**: ~10% of the image width
  - For physical units: The whole pixels nearest to a one-digit length
  - For pixel units: Rounded to nearest multiple of 5
- **Auto Bar Width**: 20% of length, made odd for symmetry, at least 3 pixels

## Working with Different Image Types

### RGB and Grayscale Images

Works directly with standard image formats:

```julia
using Colors, ScaleBar

# RGB image with scale bar
img_rgb = RGB.(fill(0.5, 512, 512))
scalebar!(img_rgb, 0.1, 10; units="μm")

# Grayscale image with scale bar
img_gray = Gray.(rand(512, 512))
scalebar!(img_gray, 0.1, 10; units="μm")
```

### Numeric Arrays

Works with raw numeric arrays. In an array of values from 0 to 1, white is 1 and black is 0. In any other array, white is the largest finite value and black the smallest; if it holds one value only, white is at least 1 and black at most 0.

```julia
# Float64 array (0.0 to 1.0)
img_float = rand(512, 512)  # Values between 0 and 1
scalebar!(img_float, 50; color=:white)

# Float64 array with values > 1.0
img_large = rand(512, 512) * 100.0  # Values between 0 and 100
scalebar!(img_large, 50; color=:white)
```

## Common Usage Examples

### Adding a Scale Bar with Physical Units

```julia
using Colors, ScaleBar

# Create a test image
img = RGB.(fill(0.5, 512, 512))

# Non-destructive with auto-calculated length
result1 = scalebar(img, 0.1; units="μm")
img_with_bar1 = result1.image
auto_physical_length = result1.physical_length  # Get the physical length that was drawn
auto_pixel_length = result1.pixel_length        # Get the length in pixels

# Non-destructive with explicit length
result2 = scalebar(img, 0.1; physical_length=10, units="μm")
img_with_bar2 = result2.image
# Access properties or use destructuring syntax
(; image, physical_length, pixel_length, units) = result2

# In-place with required length
scalebar!(img, 0.1, 10; units="μm")
```

### Adding a Scale Bar with Pixel Dimensions

```julia
using Colors, ScaleBar

# Create a test image
img = RGB.(fill(0.5, 512, 512))

# In-place with required length
scalebar!(img, 50)

# Non-destructive with auto-calculated length
result1 = scalebar(img)
img_with_bar1 = result1.image
auto_pixel_length = result1.pixel_length  # Get the actual pixel length used

# Non-destructive with explicit length
result2 = scalebar(img; length=50)
img_with_bar2 = result2.image
pixel_length = result2.pixel_length  # Should be 50
```

### Customizing Position and Appearance

```julia
using Colors, ScaleBar

# Create a test image
img = RGB.(fill(0.5, 512, 512))

# In-place with required length (top-left corner, black)
scalebar!(img, 0.1, 5; 
    position=:tl,
    width=8,
    padding=15,
    color=:black,
    units="μm")

# Non-destructive with custom appearance
result = scalebar(img, 0.1;
    physical_length=5,
    position=:tr,
    width=8,
    padding=15,
    color=:black,
    units="μm")
img_with_bar = result.image
# You can also print information about the scale bar
println("Scale bar: $(result.physical_length) $(result.units) ($(result.pixel_length) pixels)")
```

## Processing Multiple Images

Examples of processing multiple images in a batch:

```julia
using Images, ScaleBar, FileIO

# Process multiple images with in-place modification
for file in image_files
    img = load(file)
    scalebar!(img, 0.1, 10; units="μm")
    save("with_scalebar_$(file)", img)
end

# Process multiple images with non-destructive creation
processed_images = []
scale_bar_info = []
for file in image_files
    img = load(file)
    result = scalebar(img, 0.1; physical_length=10, units="μm")
    push!(processed_images, result.image)
    # Also store the scale bar information if needed
    push!(scale_bar_info, (physical_length=result.physical_length, 
                          pixel_length=result.pixel_length, 
                          units=result.units))
end
```

## Real-World Example: Microscopy Images

```julia
using Images, ScaleBar, FileIO

# Load a microscopy image
img = load("microscopy_image.tif")

# Add a scale bar (assuming pixel size is 0.05μm)
pixel_size = 0.05  # μm per pixel
result = scalebar(img, pixel_size;
    physical_length=5,   # 5μm scale bar
    position=:br,        # Bottom right
    color=:white,        # White color
    units="μm"           # Unit of both lengths, returned with the result
)

# Save the result
save("microscopy_with_scalebar.tif", result.image)

# Print information about the scale bar
println("Added scale bar: $(result.physical_length) $(result.units) ($(result.pixel_length) pixels)")
```

## Notes and Best Practices

1. For `scalebar!` functions, you must always specify the scale bar length explicitly
2. For `scalebar` functions, you can either let the length be auto-calculated or specify it explicitly 
3. The non-mutating `scalebar` function returns a named tuple with the image and scale bar information
4. You can use destructuring to extract the fields you need: `(; image, physical_length) = scalebar(...)`
5. Auto-calculated lengths are ~10% of the image width, near a one-digit physical length or a multiple of 5 pixels
6. In a numeric array from 0 to 1, a white scale bar is 1 and a black one 0; in any other numeric array they have its largest and smallest finite value
7. When saving images with scale bars, normalize numeric arrays to [0,1] range if needed
8. Choose contrasting colors for better visibility (white on dark backgrounds, black on light)
9. The in-place version (`scalebar!`) modifies the original image, while `scalebar` creates a copy
10. Position the scale bar where it doesn't obscure important image features