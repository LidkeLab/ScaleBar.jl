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
    
    # Calculate coordinates based on position
    if position == :br
        # Bottom right
        row_start = img_height - padding - width_px + 1
        row_end = img_height - padding
        col_start = img_width - padding - length_px + 1
        col_end = img_width - padding
    elseif position == :bl
        # Bottom left
        row_start = img_height - padding - width_px + 1
        row_end = img_height - padding
        col_start = max(1, padding)
        col_end = col_start + length_px - 1
    elseif position == :tr
        # Top right
        row_start = max(1, padding)
        row_end = row_start + width_px - 1
        col_start = img_width - padding - length_px + 1
        col_end = img_width - padding
    elseif position == :tl
        # Top left
        row_start = max(1, padding)
        row_end = row_start + width_px - 1
        col_start = max(1, padding)
        col_end = col_start + length_px - 1
    end
    
    # Ensure coordinates are within image bounds
    row_start = max(1, row_start)
    row_end = min(img_height, row_end)
    col_start = max(1, col_start)
    col_end = min(img_width, col_end)
    
    # Warn if the scale bar with its padding does not fit within the image dimensions
    if length_px + 2*padding > img_width || width_px + 2*padding > img_height
        drawn_length = max(0, col_end - col_start + 1)
        drawn_width = max(0, row_end - row_start + 1)
        cut = drawn_length < length_px || drawn_width < width_px
        @warn "Scale bar dimensions ($(length_px)×$(width_px)) plus padding ($(padding)) exceed image dimensions ($(img_width)×$(img_height))" *
              (cut ? "; the bar was cut to $(drawn_length)×$(drawn_width)" : "")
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
    
    # Convert symbol to RGB value
    if color == :white
        rgb_value = RGB(1.0, 1.0, 1.0)
    elseif color == :black
        rgb_value = RGB(0.0, 0.0, 0.0)
    else
        throw(ArgumentError("Unsupported color: $color. Supported colors are :white and :black"))
    end
    
    # Draw the scale bar
    img[row_start:row_end, col_start:col_end] .= rgb_value
    
    return nothing
end

"""
    draw_bar!(img, coords, color)

Draw a scale bar on a numeric array at the specified coordinates.
For numeric arrays (Float64, etc.), uses 1.0 for white and 0.0 for black.
If the array has values > 1.0, uses the maximum value for white.

# Arguments
    img::AbstractArray{<:Real} : Input image (numeric array)
    coords::Tuple : (row_start, row_end, col_start, col_end)
    color::Symbol : Color of the scale bar (:white or :black)

# Returns
    Nothing, modifies img in place
"""
function draw_bar!(img::AbstractArray{<:Real}, coords, color)
    row_start, row_end, col_start, col_end = coords
    
    # Find the maximum value in the array for scaling
    max_val = maximum(img)
    
    # Convert symbol to numeric value, using max_val for white if values > 1.0
    if color == :white
        if max_val > 1.0
            value = max_val
        else
            value = 1.0
        end
    elseif color == :black
        value = 0.0
    else
        throw(ArgumentError("Unsupported color: $color. Supported colors are :white and :black"))
    end
    
    # Draw the scale bar
    img[row_start:row_end, col_start:col_end] .= value
    
    return nothing
end

"""
    physical_to_pixels(pixel_size, physical_length)

Length of a scale bar in whole pixels. Both arguments must be positive.
"""
function physical_to_pixels(pixel_size, physical_length)
    if pixel_size <= 0
        throw(ArgumentError("pixel_size must be positive"))
    end

    if physical_length <= 0
        throw(ArgumentError("physical_length must be positive"))
    end

    return round(Int, physical_length / pixel_size)
end

"""
    add_bar!(img, length_px, position, width, padding, color)

Draw a scale bar in place and return the length that was drawn in pixels, which is shorter
than `length_px` when the bar is cut at the image edge.
"""
function add_bar!(img, length_px, position, width, padding, color)
    if length_px <= 0
        throw(ArgumentError("length must be positive"))
    end

    length_px, width_px = calculate_bar_dimensions(img, length_px, width)
    coords = get_bar_coordinates(img, position, length_px, width_px, padding)
    draw_bar!(img, coords, color)

    _, _, col_start, col_end = coords
    return col_end - col_start + 1
end
