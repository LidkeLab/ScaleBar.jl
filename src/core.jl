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

# A length without floating-point noise: 23 pixels of 1.3 are 29.9, not 29.900000000000002
tidy(x::Real) = x
tidy(x::AbstractFloat) = round(x; sigdigits=12)

"""
    physical_bar_length(length_px, pixel_size, wanted)

Physical length of a bar of `length_px` pixels. This is `wanted` as it was given when the two
agree to one part in a million.
"""
function physical_bar_length(length_px, pixel_size, wanted)
    same = isapprox(length_px * Float64(pixel_size), Float64(wanted); rtol=1e-6)
    return same ? wanted : tidy(length_px * pixel_size)
end

"""
    warn_if_rounded(length_px, pixel_size, wanted, units)

Warn when a bar of `length_px` whole pixels is more than 5% longer or shorter than `wanted`.
"""
function warn_if_rounded(length_px, pixel_size, wanted, units)
    drawn = length_px * Float64(pixel_size)
    off = drawn / Float64(wanted) - 1
    # The margin keeps a bar that is exactly 5% off from warning through floating-point error
    abs(off) > 0.05 + 1e-6 || return nothing
    
    unit = isempty(units) ? "" : " " * units
    @warn "The scale bar is $(round(drawn; sigdigits=4))$unit long, $(round(Int, 100 * abs(off)))% " *
          "$(off > 0 ? "longer" : "shorter") than the $(tidy(wanted))$unit asked for: it is drawn in whole " *
          "pixels, here $length_px of $(tidy(pixel_size))$unit"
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

# White is 1, or the largest value of a type that cannot hold 1, such as signed 16-bit pixels
full_white(::Type) = 1.0
full_white(::Type{T}) where {T<:FixedPoint} = min(1.0, Float64(typemax(T)))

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
    
    if color == :white
        level = full_white(eltype(eltype(img)))
    elseif color == :black
        level = 0.0
    else
        throw(ArgumentError("Unsupported color: $color. Supported colors are :white and :black"))
    end
    
    # Gray pixels take a gray value: the gray of RGB(1.0, 1.0, 1.0) comes out just above 1,
    # which the pixel types of image files cannot hold
    isgray = eltype(img) <: Union{AbstractGray, TransparentGray}
    value = isgray ? Gray(level) : RGB(level, level, level)
    
    # Draw the scale bar
    img[row_start:row_end, col_start:col_end] .= value
    
    return nothing
end

"""
    bar_value(img, color)

Value of a white or black bar in a numeric array: 1 or 0 when the finite values lie from 0 to 1,
else the largest or smallest finite value. An array of one value beyond that range has no
brightest and darkest; there white is at least 1 and black at most 0.
"""
function bar_value(img, color)
    # Reductions, as arrays on a GPU do not allow a loop over their elements
    darkest = minimum(x -> isfinite(x) ? x : typemax(x), img)
    brightest = maximum(x -> isfinite(x) ? x : typemin(x), img)
    
    # Also true without any finite value, when darkest is Inf and brightest -Inf
    if darkest >= 0 && brightest <= 1
        return color == :white ? full_white(typeof(brightest)) : 0.0
    elseif darkest == brightest
        return color == :white ? max(brightest, full_white(typeof(brightest))) : min(darkest, zero(darkest))
    else
        return color == :white ? brightest : darkest
    end
end

"""
    draw_bar!(img, coords, color)

Draw a scale bar on a numeric array at the specified coordinates. In an array of values from 0
to 1, white is 1 and black is 0. In any other array, white is the largest finite value and black
the smallest; if it holds one value only, white is at least 1 and black at most 0.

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
    
    value = bar_value(img, color)
    
    # Draw the scale bar
    img[row_start:row_end, col_start:col_end] .= value
    
    return nothing
end
