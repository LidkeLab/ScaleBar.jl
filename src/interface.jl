"""
    scalebar!(img, pixel_size, physical_length; kwargs...)

Add a scale bar to an image in-place, using physical units.

# Arguments
    img::AbstractArray : Input image
    pixel_size::Real : Size of each pixel in physical units (e.g., nm, μm)
    physical_length::Real : Length of the scale bar in physical units

# Keyword Arguments
    position::Symbol : Position of the scale bar (`:tl`, `:tr`, `:bl`, `:br`), default: `:br`
    width::Integer : Width of the scale bar in pixels, default: auto-calculated
    padding::Integer : Padding from the edge of the image in pixels, default: 10
    color::Symbol : Color of the scale bar (`:white` or `:black`), default: `:white`. In an
        array of numbers these are the largest and the smallest finite value of the array; in an
        array of one value, white is at least 1 and black at most 0
    units::String : Name of the unit of `pixel_size` and `physical_length` (e.g., "nm", "μm"), used
        in warnings, default: "". Both lengths must be in this unit: nothing is converted

# Returns
    Nothing, modifies img in-place. The bar is drawn to the nearest whole pixel, with a warning
    when that is more than 5% off the length asked for. A bar too long for the image is cut at
    the image edge, and a warning gives the length that was drawn, in pixels. `scalebar` returns
    the length that was drawn.

# Examples
```julia
using Colors, ScaleBar

# Create a test image with gray background for better visibility
img = RGB.(fill(0.5, 512, 512))

# Add a scale bar representing 10μm (assuming 0.1μm per pixel)
scalebar!(img, 0.1, 10; position=:br, units="μm")
```
"""
function scalebar!(
    img::AbstractArray,
    pixel_size::Real,
    physical_length::Real;
    position::Symbol = :br,
    width::Union{Integer, Nothing} = nothing,
    padding::Integer = 10,
    color::Symbol = :white,
    units::String = ""
)
    # Validate inputs
    if pixel_size <= 0
        throw(ArgumentError("pixel_size must be positive"))
    end
    
    if physical_length <= 0
        throw(ArgumentError("physical_length must be positive"))
    end
    
    if !(position in [:br, :bl, :tr, :tl])
        throw(ArgumentError("Position must be one of :br, :bl, :tr, :tl"))
    end
    
    # Calculate length in pixels
    length_px = round(Int, physical_length / pixel_size)
    
    # Calculate bar width
    if isnothing(width)
        # Width is 20% of the length by default, rounded to nearest odd number for symmetry
        width_px = max(3, round(Int, 0.2 * length_px))
        # Ensure odd number for symmetric appearance
        width_px = width_px % 2 == 0 ? width_px + 1 : width_px
    else
        width_px = Int(width)
    end
    
    # Get coordinates for the scale bar
    coords = get_bar_coordinates(img, position, length_px, width_px, padding)
    
    # Draw the scale bar
    draw_bar!(img, coords, color)
    
    # For a bar cut at the image edge, get_bar_coordinates has warned with the length drawn
    if coords[4] - coords[3] + 1 == length_px
        warn_if_rounded(length_px, pixel_size, physical_length, units)
    end
    
    return nothing
end

"""
    scalebar!(img, length; kwargs...)

Add a scale bar to an image in-place, specifying dimensions in pixels.

# Arguments
    img::AbstractArray : Input image
    length::Integer : Length of the scale bar in pixels

# Keyword Arguments
    position::Symbol : Position of the scale bar (`:tl`, `:tr`, `:bl`, `:br`), default: `:br`
    width::Integer : Width of the scale bar in pixels, default: auto-calculated
    padding::Integer : Padding from the edge of the image in pixels, default: 10
    color::Symbol : Color of the scale bar (`:white` or `:black`), default: `:white`. In an
        array of numbers these are the largest and the smallest finite value of the array; in an
        array of one value, white is at least 1 and black at most 0

# Returns
    Nothing, modifies img in-place. A bar too long for the image is cut at the image edge, and
    a warning gives the length that was drawn, in pixels.

# Examples
```julia
using Colors, ScaleBar

# Create a test image with gray background for better visibility
img = RGB.(fill(0.5, 512, 512))

# Add a 50-pixel scale bar
scalebar!(img, 50; position=:br)
```
"""
function scalebar!(
    img::AbstractArray,
    length::Integer;
    position::Symbol = :br,
    width::Union{Integer, Nothing} = nothing,
    padding::Integer = 10,
    color::Symbol = :white
)
    # Validate inputs
    if length <= 0
        throw(ArgumentError("length must be positive"))
    end
    
    if !(position in [:br, :bl, :tr, :tl])
        throw(ArgumentError("Position must be one of :br, :bl, :tr, :tl"))
    end
    
    # Calculate bar width (length is explicit)
    if isnothing(width)
        # Width is 20% of the length by default, rounded to nearest odd number for symmetry
        width_px = max(3, round(Int, 0.2 * length))
        # Ensure odd number for symmetric appearance
        width_px = width_px % 2 == 0 ? width_px + 1 : width_px
    else
        width_px = Int(width)
    end
    
    # Get coordinates for the scale bar
    coords = get_bar_coordinates(img, position, length, width_px, padding)
    
    # Draw the scale bar
    draw_bar!(img, coords, color)
    
    return nothing
end

"""
    scalebar(img, pixel_size; physical_length=nothing, kwargs...)

Create a new image with a scale bar, using physical units.

# Arguments
    img::AbstractArray : Input image
    pixel_size::Real : Size of each pixel in physical units (e.g., nm, μm)

# Keyword Arguments
    physical_length::Union{Real, Nothing} : Length of the scale bar in physical units, default: auto-calculated
    position::Symbol : Position of the scale bar (`:tl`, `:tr`, `:bl`, `:br`), default: `:br`
    width::Union{Integer, Nothing} : Width of the scale bar in pixels, default: auto-calculated
    padding::Integer : Padding from the edge of the image in pixels, default: 10
    color::Symbol : Color of the scale bar (`:white` or `:black`), default: `:white`. In an
        array of numbers these are the largest and the smallest finite value of the array; in an
        array of one value, white is at least 1 and black at most 0
    units::String : Name of the unit of `pixel_size` and `physical_length` (e.g., "nm", "μm"),
        returned with the result, default: "". Both lengths must be in this unit: nothing is
        converted, and no text is drawn on the image

# Returns
    A named tuple containing:
    - image: A new image with the scale bar added
    - physical_length: The physical length of the bar that was drawn
    - pixel_length: The length of the bar that was drawn, in pixels
    - units: The units of the physical length

The bar is drawn to the nearest whole pixel, so `physical_length` can differ from the length
asked for: 1 μm at 0.65 μm per pixel is drawn as 2 pixels and returned as 1.3. A difference of
more than 5% gives a warning. A bar too long for the image is cut at the image edge, with a
warning.

# Examples
```julia
using Colors, ScaleBar

# Create a test image with gray background for better visibility
img = RGB.(fill(0.5, 512, 512))

# Add a scale bar with auto-calculated length (assuming 0.1μm per pixel)
result = scalebar(img, 0.1; position=:br, units="μm")
img_with_bar1 = result.image
physical_length = result.physical_length  # The physical length that was drawn
pixel_length = result.pixel_length        # The length in pixels
units = result.units                      # The units of the physical length

# Add a scale bar with explicit length of 10μm
result = scalebar(img, 0.1; physical_length=10, position=:br, units="μm")
img_with_bar2 = result.image

# Using destructuring syntax
(; image, physical_length, pixel_length, units) = scalebar(img, 0.1; position=:br, units="μm")
```
"""
function scalebar(
    img::AbstractArray,
    pixel_size::Real;
    physical_length::Union{Real, Nothing} = nothing,
    position::Symbol = :br,
    width::Union{Integer, Nothing} = nothing,
    padding::Integer = 10,
    color::Symbol = :white,
    units::String = ""
)
    # Create a copy of the input image
    img_copy = copy(img)

    if isnothing(physical_length)
        # Calculate default length: 10% of the image width in physical units
        img_width = size(img, 2)
        bar_physical_length = 0.1 * img_width * pixel_size
        
        # Round to a nice value for the scale bar
        magnitude = 10^floor(log10(bar_physical_length))
        bar_physical_length = round(bar_physical_length / magnitude) * magnitude
        
        # Draw the nearest whole pixels. No length was asked for, so there is none to warn about
        length_px = round(Int, bar_physical_length / pixel_size)
        bar_physical_length = tidy(bar_physical_length)
        scalebar!(img_copy, length_px; position=position, width=width, padding=padding, color=color)
    else
        bar_physical_length = physical_length
        scalebar!(
            img_copy,
            pixel_size,
            physical_length;
            position=position,
            width=width,
            padding=padding,
            color=color,
            units=units
        )
        length_px = round(Int, physical_length / pixel_size)
    end
    
    # Report the length that was drawn: whole pixels, cut at the image edge
    col_start, col_end = bar_columns(img, position, length_px, padding)
    bar_pixel_length = Int(col_end - col_start + 1)
    bar_physical_length = bar_pixel_length < length_px ? tidy(bar_pixel_length * pixel_size) :
                          physical_bar_length(length_px, pixel_size, bar_physical_length)
    
    # Return a named tuple with the image and scale bar info
    return (
        image = img_copy, 
        physical_length = bar_physical_length, 
        pixel_length = bar_pixel_length, 
        units = units
    )
end

"""
    scalebar(img; length=nothing, kwargs...)

Create a new image with a scale bar, specifying dimensions in pixels.

# Arguments
    img::AbstractArray : Input image

# Keyword Arguments
    length::Union{Integer, Nothing} : Length of the scale bar in pixels, default: auto-calculated.
        An image of 25 pixels or fewer across needs a length
    position::Symbol : Position of the scale bar (`:tl`, `:tr`, `:bl`, `:br`), default: `:br`
    width::Union{Integer, Nothing} : Width of the scale bar in pixels, default: auto-calculated
    padding::Integer : Padding from the edge of the image in pixels, default: 10
    color::Symbol : Color of the scale bar (`:white` or `:black`), default: `:white`. In an
        array of numbers these are the largest and the smallest finite value of the array; in an
        array of one value, white is at least 1 and black at most 0

# Returns
    A named tuple containing:
    - image: A new image with the scale bar added
    - pixel_length: The length of the scale bar in pixels

A bar too long for the image is cut at the image edge, with a warning; `pixel_length` is then
the length that was drawn, not the length asked for.

# Examples
```julia
using Colors, ScaleBar

# Create a test image with gray background for better visibility
img = RGB.(fill(0.5, 512, 512))

# Add a scale bar with auto-calculated length
result = scalebar(img; position=:br)
img_with_bar1 = result.image
pixel_length = result.pixel_length  # The length in pixels that was used

# Add a 50-pixel scale bar with explicit length
result = scalebar(img; length=50, position=:br)
img_with_bar2 = result.image

# Using destructuring syntax
(; image, pixel_length) = scalebar(img; position=:br)
```
"""
function scalebar(
    img::AbstractArray;
    length::Union{Integer, Nothing} = nothing,
    position::Symbol = :br,
    width::Union{Integer, Nothing} = nothing,
    padding::Integer = 10,
    color::Symbol = :white
)
    # Create a copy of the input image
    img_copy = copy(img)

    # Determine the pixel length of the scale bar
    bar_pixel_length = length
    
    if isnothing(length)
        # Calculate default length: 10% of the image width, rounded to nearest 5
        img_width = size(img, 2)
        bar_pixel_length = round(Int, 0.1 * img_width)
        # Round to nearest 5
        bar_pixel_length = 5 * round(Int, bar_pixel_length / 5)
    end
    
    # Add the scale bar to the copy
    scalebar!(
        img_copy,
        bar_pixel_length;
        position=position,
        width=width,
        padding=padding,
        color=color
    )
    
    # A bar cut at the image edge is reported at the length that was drawn
    col_start, col_end = bar_columns(img, position, bar_pixel_length, padding)
    if col_end - col_start + 1 < bar_pixel_length
        bar_pixel_length = col_end - col_start + 1
    end
    
    # Return a named tuple with the image and scale bar info
    return (
        image = img_copy, 
        pixel_length = bar_pixel_length
    )
end