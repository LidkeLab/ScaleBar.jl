"""
    calculate_bar_dimensions(img, length, width)

Calculate dimensions for the scale bar based on image size.

# Arguments
    img::AbstractArray : Input image
    length::Union{Integer, Nothing} : Length of the scale bar in pixels (or nothing for auto)
    width::Union{Integer, Nothing} : Width of the scale bar in pixels (or nothing for auto)

# Returns
    Tuple of (length_px, width_px) : The dimensions of the scale bar in pixels
"""
function calculate_bar_dimensions(img, length, width)
    if isnothing(length)
        # Calculate default length: 10% of the image width, rounded to nearest 5
        img_width = size(img, 2)
        length_px = round(Int, 0.1 * img_width)
        # Round to nearest 5
        length_px = 5 * round(Int, length_px / 5)
    else
        length_px = Int(length)
    end
    
    if isnothing(width)
        # Width is 20% of the length by default, rounded to nearest odd number for symmetry
        width_px = max(3, round(Int, 0.2 * length_px))
        # Ensure odd number for symmetric appearance
        width_px = width_px % 2 == 0 ? width_px + 1 : width_px
    else
        width_px = Int(width)
    end
    
    return length_px, width_px
end

"""
    bar_columns(img, position, length_px, padding)

First and last image column of a scale bar, cut at the image edges.
"""
function bar_columns(img, position, length_px, padding)
    img_width = size(img, 2)

    if position in (:br, :tr)
        col_start = img_width - padding - length_px + 1
        col_end = img_width - padding
    else
        # Without padding the bar starts at the first column
        col_start = max(1, padding)
        col_end = col_start + length_px - 1
    end

    return max(1, col_start), min(img_width, col_end)
end

"""
    physical_bar_length(length_px, pixel_size, wanted)

Physical length of a bar of `length_px` pixels. This is `wanted` as it was given when the two
agree to one part in a million, so that floating-point error does not reach the result.
"""
function physical_bar_length(length_px, pixel_size, wanted)
    drawn = length_px * pixel_size
    return isapprox(drawn, wanted; rtol=1e-6) ? wanted : drawn
end

"""
    warn_if_rounded(length_px, pixel_size, wanted, units)

Warn when a bar of `length_px` whole pixels is more than 5% longer or shorter than `wanted`.
"""
function warn_if_rounded(length_px, pixel_size, wanted, units)
    drawn = length_px * pixel_size
    off = drawn / wanted - 1
    abs(off) > 0.05 || return nothing
    
    unit = isempty(units) ? "" : " " * units
    @warn "The scale bar is $(round(float(drawn); sigdigits=4))$unit long, $(round(Int, 100 * abs(off)))% " *
          "$(off > 0 ? "longer" : "shorter") than the $wanted$unit asked for: it is drawn in whole pixels, " *
          "here $length_px of $pixel_size$unit"
    return nothing
end

"""
    get_bar_coordinates(img, position, length_px, width_px, padding)

Calculate the coordinates for placing a scale bar on an image.

# Arguments
    img::AbstractArray : Input image
    position::Symbol : Position indicator (one of :br, :bl, :tr, :tl)
    length_px::Integer : Length of the scale bar in pixels
    width_px::Integer : Width of the scale bar in pixels
    padding::Integer : Padding from the edge of the image in pixels

# Returns
    Tuple of (row_start, row_end, col_start, col_end) : Coordinates for the scale bar
"""
function get_bar_coordinates(img, position, length_px, width_px, padding)
    img_height, img_width = size(img, 1), size(img, 2)
    
    # Validate inputs
    if !(position in [:br, :bl, :tr, :tl])
        throw(ArgumentError("Position must be one of :br, :bl, :tr, :tl"))
    end
    
    if length_px <= 0 || width_px <= 0
        throw(ArgumentError("Length and width must be positive"))
    end
    
    if padding < 0
        throw(ArgumentError("Padding must be non-negative"))
    end
    
    # Calculate coordinates based on position; columns are already within image bounds
    col_start, col_end = bar_columns(img, position, length_px, padding)
    if position == :br
        # Bottom right
        row_start = img_height - padding - width_px + 1
        row_end = img_height - padding
    elseif position == :bl
        # Bottom left
        row_start = img_height - padding - width_px + 1
        row_end = img_height - padding
    elseif position == :tr
        # Top right
        row_start = padding
        row_end = padding + width_px - 1
    elseif position == :tl
        # Top left
        row_start = padding
        row_end = padding + width_px - 1
    end
    
    # Ensure rows are within image bounds
    row_start = max(1, row_start)
    row_end = min(img_height, row_end)
    
    # Warn if the scale bar with its padding does not fit within image dimensions
    if length_px + 2*padding > img_width || width_px + 2*padding > img_height
        drawn_length = col_end - col_start + 1
        cut = 0 < drawn_length < length_px && row_start <= row_end
        @warn "Scale bar dimensions ($(length_px)×$(width_px)) plus padding ($(padding)) exceed image dimensions ($(img_width)×$(img_height))" *
              (cut ? "; the bar was cut to a length of $(drawn_length) pixels" : "")
    end
    
    # Verify that valid rectangle can be created
    if row_end < row_start || col_end < col_start
        throw(ErrorException("Cannot place scale bar: coordinates invalid"))
    end
    
    return row_start, row_end, col_start, col_end
end

"""
    draw_bar!(img, coords, color)

Draw a scale bar on an image at the specified coordinates.

# Arguments
    img::AbstractArray : Input image
    coords::Tuple : (row_start, row_end, col_start, col_end)
    color::Symbol : Color of the scale bar (:white or :black)

# Returns
    Nothing, modifies img in place
"""
function draw_bar!(img::AbstractArray{<:Colorant}, coords, color)
    row_start, row_end, col_start, col_end = coords
    
    # Convert symbol to RGB value. Whole numbers, because the gray value of RGB(1.0, 1.0, 1.0)
    # rounds to just above 1, which the gray types of image files cannot hold
    if color == :white
        rgb_value = RGB(1, 1, 1)
    elseif color == :black
        rgb_value = RGB(0, 0, 0)
    else
        throw(ArgumentError("Unsupported color: $color. Supported colors are :white and :black"))
    end
    
    # Draw the scale bar
    img[row_start:row_end, col_start:col_end] .= rgb_value
    
    return nothing
end

"""
    value_range(img)

Smallest and largest finite value of a numeric array. An array of one value has no darkest and
brightest, so its range is widened to include 0 and 1; without a finite value it is 0 to 1.
"""
function value_range(img::AbstractArray{T}) where {T<:Real}
    finite = Iterators.filter(isfinite, img)
    isempty(finite) && return zero(T), one(T)
    lo, hi = extrema(finite)
    return lo == hi ? (min(lo, zero(lo)), max(hi, one(hi))) : (lo, hi)
end

"""
    draw_bar!(img, coords, color)

Draw a scale bar on a numeric array at the specified coordinates. White is the largest finite
value of the array and black the smallest, so the bar is the brightest or darkest part of the
image whatever its range. In an array of one value, white is at least 1 and black at most 0.

# Arguments
    img::AbstractArray{<:Real} : Input image (numeric array)
    coords::Tuple : (row_start, row_end, col_start, col_end)
    color::Symbol : Color of the scale bar (:white or :black)

# Returns
    Nothing, modifies img in place
"""
function draw_bar!(img::AbstractArray{<:Real}, coords, color)
    row_start, row_end, col_start, col_end = coords
    
    if !(color in (:white, :black))
        throw(ArgumentError("Unsupported color: $color. Supported colors are :white and :black"))
    end
    
    darkest, brightest = value_range(img)
    
    # Draw the scale bar
    img[row_start:row_end, col_start:col_end] .= color == :white ? brightest : darkest
    
    return nothing
end
