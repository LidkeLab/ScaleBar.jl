using ScaleBar
using Test
using Colors

@testset "Edge Cases and Error Conditions" begin

    @testset "Tiny images" begin

        @testset "Very small image (50×50)" begin
            img = RGB.(fill(0.5, 50, 50))

            # Auto-calculated bar should work
            result = scalebar(img; position=:br)
            @test result.pixel_length > 0
            @test result.pixel_length <= 50

            # Explicit small bar should work
            scalebar!(img, 10; position=:br)
            @test any(img .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Minimum size image (10×10)" begin
            img = RGB.(fill(0.5, 10, 10))

            # Auto-calculated fails for very small images (10% of 10 = 1, rounds to 0)
            @test_throws ArgumentError scalebar(img; position=:br, padding=1)


            # Small explicit bar
            img2 = RGB.(fill(0.5, 10, 10))
            scalebar!(img2, 5; position=:br, padding=1, width=2)
            @test any(img2 .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Single row or column image" begin
            # These are extreme edge cases that may fail
            img_row = RGB.(fill(0.5, 1, 100))
            result_row = scalebar(img_row; length=50, padding=0)
            @test result_row.pixel_length == 50

            img_col = RGB.(fill(0.5, 100, 1))
            result_col = scalebar(img_col; length=1, padding=0)
            @test result_col.pixel_length == 1
        end
    end

    @testset "Large images" begin

        @testset "High resolution image (2048×2048)" begin
            img = RGB.(fill(0.5, 2048, 2048))

            result = scalebar(img; position=:br)
            # Auto-calculated: 10% of 2048 ≈ 205, rounded to 205
            @test result.pixel_length > 0
            @test result.pixel_length < 2048

            # Large explicit bar
            scalebar!(img, 500; position=:br)
            @test any(img .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Very large bar on large image" begin
            img = RGB.(fill(0.5, 1024, 1024))
            scalebar!(img, 800; position=:br, padding=10)

            @test any(img .== RGB(1.0, 1.0, 1.0))
        end
    end

    @testset "Extreme padding values" begin

        @testset "Zero padding" begin
            img = RGB.(fill(0.5, 512, 512))
            scalebar!(img, 50; padding=0, position=:br)

            # Bar should be at the very edge
            @test img[512, 512] == RGB(1.0, 1.0, 1.0)
        end

        @testset "Large padding" begin
            img = RGB.(fill(0.5, 512, 512))
            scalebar!(img, 50; padding=100, position=:br)

            # Bar should be far from edges
            @test img[512, 512] != RGB(1.0, 1.0, 1.0)
            @test any(img .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Padding that causes bar to barely fit" begin
            img = RGB.(fill(0.5, 100, 100))
            # Padding that leaves just enough room
            scalebar!(img, 50; padding=25, position=:br)
            @test any(img .== RGB(1.0, 1.0, 1.0))
        end
    end

    @testset "Extreme bar dimensions" begin

        @testset "Very thin bar" begin
            img = RGB.(fill(0.5, 512, 512))
            scalebar!(img, 100; width=1, position=:br)

            # Should still create a bar
            @test any(img .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Very thick bar" begin
            img = RGB.(fill(0.5, 512, 512))
            scalebar!(img, 100; width=100, position=:br)

            # Should create a square-ish bar
            @test any(img .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Very short bar" begin
            img = RGB.(fill(0.5, 512, 512))
            scalebar!(img, 5; position=:br, padding=10)

            @test any(img .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Very long bar" begin
            img = RGB.(fill(0.5, 512, 512))
            scalebar!(img, 400; position=:br, padding=10)

            @test any(img .== RGB(1.0, 1.0, 1.0))
        end
    end

    @testset "Extreme physical values" begin

        @testset "Very small pixel size" begin
            img = RGB.(fill(0.5, 512, 512))
            result = scalebar(img, 0.001; physical_length=1.0, units="nm")

            # 1000 pixels on a 512-pixel image: cut to 512 less the padding of 10
            @test result.pixel_length == 502
            @test result.physical_length ≈ 0.502
        end

        @testset "Very large pixel size" begin
            img = RGB.(fill(0.5, 512, 512))
            result = scalebar(img, 100.0; physical_length=1000.0, units="mm")

            @test result.pixel_length == 10  # 1000 / 100
            @test result.physical_length == 1000.0
        end

        @testset "Physical length equals pixel size" begin
            img = RGB.(fill(0.5, 512, 512))
            result = scalebar(img, 1.0; physical_length=1.0)

            @test result.pixel_length == 1
        end

        @testset "Fractional pixel calculation" begin
            img = RGB.(fill(0.5, 512, 512))
            # Results in 50.5 pixels, should round to 50 or 51
            result = scalebar(img, 0.99; physical_length=50.0)

            @test result.pixel_length in [50, 51]
        end
    end

    @testset "Bar larger than image" begin

        @testset "Bar length exceeds image width" begin
            img = RGB.(fill(0.5, 100, 100))

            # This should trigger a warning but still execute
            @test_logs (:warn,) scalebar!(img, 150; position=:br, padding=10)
        end

        @testset "Bar width exceeds image height" begin
            img = RGB.(fill(0.5, 100, 100))

            @test_logs (:warn,) scalebar!(img, 50; width=150, position=:br, padding=10)
        end

        @testset "Bar dimensions plus padding exceed image" begin
            img = RGB.(fill(0.5, 100, 100))

            # 80 pixels + 2*20 padding = 120 > 100
            @test_logs (:warn,) scalebar!(img, 80; padding=20, position=:br)
        end

        # Length of the bar measured in the image: columns holding at least one bar pixel
        drawn_length(img) = count(any(img .== RGB(1.0, 1.0, 1.0); dims=1))

        @testset "Reported length is the drawn length ($pos, padding $padding)" for
                pos in (:br, :bl, :tr, :tl), padding in (0, 1, 10)
            img = RGB.(fill(0.5, 100, 100))
            # On the left the bar starts at column `padding`, or at column 1 without padding
            room = pos in (:br, :tr) ? 100 - padding : 101 - max(1, padding)
            warning = Regex("cut to a length of $room pixels")

            # Longer than the image
            result = @test_logs (:warn, warning) scalebar(img; length=150, width=5, position=pos, padding=padding)
            @test result.pixel_length == drawn_length(result.image) == room

            result = @test_logs (:warn, warning) scalebar(img, 0.02;
                physical_length=5, width=5, position=pos, padding=padding)
            @test result.pixel_length == drawn_length(result.image) == room
            @test result.physical_length ≈ 0.02 * room

            # Fits: drawn and reported at the length asked for, in the type asked for
            result = @test_logs scalebar(img; length=Int32(50), position=pos, padding=padding)
            @test result.pixel_length === Int32(50)
            @test drawn_length(result.image) == 50

            result = @test_logs scalebar(img, 0.02; physical_length=1, position=pos, padding=padding)
            @test result.pixel_length == drawn_length(result.image) == 50
            @test result.physical_length === 1
        end

        @testset "Warning names a cut length only for a bar that was cut and drawn" begin
            # 85 pixels + 10 padding fits on one side; only the far margin is short
            img = RGB.(fill(0.5, 100, 100))
            result = @test_logs (:warn, r"exceed image dimensions \(100×100\)$") scalebar(img; length=85, position=:br)
            @test result.pixel_length == drawn_length(result.image) == 85

            # No room for any bar
            img = RGB.(fill(0.5, 10, 10))
            @test_logs (:warn, r"exceed image dimensions \(10×10\)$") begin
                @test_throws ErrorException scalebar(img; length=20)
            end
        end
    end

    @testset "Physical length is the length drawn in whole pixels" begin
        drawn_length(img) = count(any(img .== 1.0; dims=1))
        img = fill(0.5, 200, 200)
        img[1, 1:2] .= (0.0, 0.9)

        # 1 unit is within 5% of a whole number of pixels, or exactly 5% off: no warning
        for pixel_size in (0.065, 0.097, 0.108, 0.13, 0.16, 0.19, 0.21, 0.19f0, 0.21f0)
            result = @test_logs scalebar(zeros(200, 200), pixel_size; physical_length=1)
            @test result.pixel_length == drawn_length(result.image) == round(Int, 1 / pixel_size)
            @test result.physical_length ≈ result.pixel_length * pixel_size
            @test_logs scalebar!(copy(img), pixel_size, 1)
        end

        # More than 5% off: the warning gives the length drawn, in place too
        for (pixel_size, pixels, warning) in ((0.267, 4, r"1\.068 μm long, 7% longer than the 1 μm asked for"),
                                              (0.4, 2, r"0\.8 μm long, 20% shorter than the 1 μm asked for"),
                                              (0.65, 2, r"1\.3 μm long, 30% longer than the 1 μm asked for"))
            result = @test_logs (:warn, warning) scalebar(zeros(200, 200), pixel_size; physical_length=1, units="μm")
            @test result.pixel_length == drawn_length(result.image) == pixels
            @test result.physical_length ≈ pixels * pixel_size
            @test_logs (:warn, warning) scalebar!(copy(img), pixel_size, 1; units="μm")
        end

        # A whole number of pixels: the length asked for, as it was given
        for (pixel_size, asked) in ((0.1, 0.3), (0.1, 0.7), (0.1f0, 1), (0.01, 0.57))
            result = @test_logs scalebar(img, pixel_size; physical_length=asked)
            @test result.physical_length === asked
        end

        # No floating-point noise in a length that may become a label
        @test scalebar(img, 1.3; physical_length=30).physical_length === 29.9
        @test scalebar(zeros(100, 300), 0.01).physical_length === 0.3

        # Unsigned rational pixel sizes: 3 pixels of 3/10 against 1
        @test_logs (:warn, r"0\.9 long, 10% shorter than the 1 asked for") scalebar!(copy(img), UInt(3)//UInt(10), 1)

        # Cut at the edge, by however little: the length drawn
        result = @test_logs (:warn, r"cut") scalebar(zeros(1, 1_000_000), 1; physical_length=1_000_001, width=1, padding=0)
        @test result.physical_length === result.pixel_length === 1_000_000

        # Automatic: no length was asked for, so no warning, and the length returned is the one drawn
        for pixel_size in (0.065, 0.1, 0.13, 0.16, 0.65), width in (40, 64, 128, 512)
            result = @test_logs scalebar(zeros(100, width), pixel_size)
            @test result.pixel_length == drawn_length(result.image)
            @test result.physical_length ≈ result.pixel_length * pixel_size
        end
        for (pixel_size, width, pixels) in ((0.065, 40, 5), (0.108, 512, 56), (0.16, 64, 6), (0.65, 512, 46))
            @test scalebar(zeros(100, width), pixel_size).pixel_length === pixels
        end
        @test scalebar(zeros(100, 200), 0.65; physical_length=5, padding=UInt(10)).pixel_length === 8
    end

    @testset "White and black in gray and color images as read from files" begin
        N0f8, N0f16 = Colors.FixedPointNumbers.N0f8, Colors.FixedPointNumbers.N0f16
        Q0f15 = Colors.FixedPointNumbers.Q0f15  # signed 16-bit files; its largest value is just below 1
        for T in (Gray{N0f8}, Gray{N0f16}, GrayA{N0f8}, GrayA{N0f16}, Gray{Bool}, Gray{Float32}, Gray{Q0f15},
                  RGB{N0f8}, RGB{N0f16}, RGBA{N0f8}, RGBA{N0f16}, RGB{Q0f15}, HSV{Float32})
            white = convert(T, eltype(T) == Q0f15 ? Gray(typemax(Q0f15)) : Gray{Bool}(true))
            black = convert(T, Gray(zero(eltype(T))))
            for (color, value, background) in ((:white, white, black), (:black, black, white))
                img = fill(background, 100, 200)
                result = scalebar(img, 0.1; physical_length=2, color=color)
                @test eltype(result.image) == T
                @test all(==(value), result.image[86:90, 171:190])
                @test count(==(value), result.image) == 5 * 20
                scalebar!(img, 20; color=color)
                @test img == result.image
            end
        end
    end

    @testset "White and black in arrays of numbers" begin
        ramp = collect(reshape(range(0, 1; length=100 * 200), 100, 200))
        bar(img; kw...) = scalebar(img; length=20, kw...).image[88, 185]

        # From 0 to 1 white is 1 and black is 0, however dim the image; beyond, its own extremes
        unit = (ramp, 0.2 .+ 0.1 .* ramp, 1e-4 .* ramp, Float32.(0.5 .* ramp))
        beyond = (1000 .+ 100 .* ramp, -6 .+ 3 .* ramp, 1.5 .* ramp, 0.5 .- ramp, Float32.(0.5 .+ ramp),
                  round.(Int, 1000 .* ramp), round.(UInt16, 100 .+ 1000 .* ramp))
        for img in (unit..., beyond...)
            lo, hi = any(i -> i === img, unit) ? (zero(eltype(img)), one(eltype(img))) : extrema(img)
            @test bar(img) === hi
            @test bar(img; color=:black) === lo

            # NaN and Inf are not brightness
            eltype(img) <: AbstractFloat || continue
            img[50, 1:3] .= (NaN, Inf, -Inf)
            @test bar(img) === hi
            @test bar(img; color=:black) === lo
        end

        # One value, or none that is finite
        for (value, white, black) in ((0.0, 1.0, 0.0), (0.5, 1.0, 0.0), (100.0, 100.0, 0.0), (-5.0, 1.0, -5.0), (NaN, 1.0, 0.0))
            @test bar(fill(value, 100, 200)) === white
            @test bar(fill(value, 100, 200); color=:black) === black
        end
        @test bar(fill!(Matrix{Union{Float32, Float64}}(undef, 100, 200), NaN)) === 1.0
        @test bar(falses(100, 200)) === true
        @test bar(trues(100, 200); color=:black) === false

        # Arrays that allow no loop over their elements, as on a GPU
        for (color, value) in ((:white, 2.0), (:black, -1.0))
            img = NoScalarRead(3 .* ramp .- 1)
            scalebar!(img, 20; color=color)
            @test img.data[88, 185] === value
        end
    end

    @testset "Unusual image types" begin

        @testset "Int array" begin
            img = fill(128, 512, 512)
            # Int arrays should work with Real dispatch
            scalebar!(img, 50; position=:br, color=:white)

            # White should use max value
            @test any(img .== 128)  # Uses max value in array
        end

        @testset "Different float precisions" begin
            # Float16
            img_f16 = fill(Float16(0.5), 256, 256)
            scalebar!(img_f16, 50; position=:br)
            @test any(img_f16 .== Float16(1.0))

            # BigFloat
            img_big = fill(BigFloat(0.5), 100, 100)
            scalebar!(img_big, 20; position=:br)
            @test any(img_big .== BigFloat(1.0))
        end

        @testset "Grayscale with different eltype" begin
            img_gray_f32 = Gray{Float32}.(fill(0.5f0, 256, 256))
            scalebar!(img_gray_f32, 50; position=:br)
            @test any(gray.(img_gray_f32) .≈ 1.0f0)
        end
    end

    @testset "Error conditions - comprehensive" begin

        @testset "Invalid position symbols" begin
            img = RGB.(fill(0.5, 512, 512))

            @test_throws ArgumentError scalebar!(img, 50; position=:center)
            @test_throws ArgumentError scalebar!(img, 50; position=:top)
            @test_throws ArgumentError scalebar!(img, 50; position=:bottom)
            @test_throws ArgumentError scalebar!(img, 50; position=:left)
            @test_throws ArgumentError scalebar!(img, 50; position=:right)
            @test_throws ArgumentError scalebar!(img, 50; position=:middle)
        end

        @testset "Invalid colors" begin
            img = RGB.(fill(0.5, 512, 512))

            @test_throws ArgumentError scalebar!(img, 50; color=:red)
            @test_throws ArgumentError scalebar!(img, 50; color=:blue)
            @test_throws ArgumentError scalebar!(img, 50; color=:green)
            @test_throws ArgumentError scalebar!(img, 50; color=:gray)
        end

        @testset "Invalid numerical parameters" begin
            img = RGB.(fill(0.5, 512, 512))

            # Zero/negative length
            @test_throws ArgumentError scalebar!(img, 0)
            @test_throws ArgumentError scalebar!(img, -10)

            # Zero/negative pixel_size
            @test_throws ArgumentError scalebar!(img, 0.0, 50.0)
            @test_throws ArgumentError scalebar!(img, -1.0, 50.0)

            # Zero/negative physical_length
            @test_throws ArgumentError scalebar!(img, 1.0, 0.0)
            @test_throws ArgumentError scalebar!(img, 1.0, -50.0)

            # Negative padding
            @test_throws ArgumentError scalebar!(img, 50; padding=-5)
        end
    end

    @testset "Boundary coordinate calculations" begin

        @testset "Bar exactly fits in image" begin
            img = RGB.(fill(0.5, 100, 100))
            # Bar of 80 pixels with padding 10 exactly fits
            scalebar!(img, 80; width=80, padding=10, position=:br)

            # Should work without error
            @test any(img .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Coordinates at exact boundaries" begin
            img = RGB.(fill(0.5, 100, 100))

            # Test all corners with maximum bar size
            positions = [:br, :bl, :tr, :tl]
            for pos in positions
                img_test = RGB.(fill(0.5, 100, 100))
                scalebar!(img_test, 50; width=20, padding=0, position=pos)
                @test any(img_test .== RGB(1.0, 1.0, 1.0))
            end
        end

        @testset "Rounding edge cases" begin
            img = RGB.(fill(0.5, 512, 512))

            # Pixel size that results in fractional pixels
            result = scalebar(img, 0.333; physical_length=10.0)
            @test result.pixel_length == round(Int, 10.0 / 0.333)

            # Very small difference
            result2 = scalebar(img, 0.999; physical_length=100.0)
            @test result2.pixel_length isa Integer
        end
    end

    @testset "Special numeric values" begin

        @testset "NaN handling" begin
            img = fill(0.5, 512, 512)
            img[1, 1] = NaN

            # Should handle NaN in image
            @test_nowarn scalebar!(img, 50; position=:br)
        end

        @testset "Inf handling" begin
            img = fill(0.5, 512, 512)
            img[1, 1] = Inf

            # Should handle Inf in image
            @test_nowarn scalebar!(img, 50; position=:br)
        end

        @testset "Very large values in array" begin
            img = fill(1e10, 512, 512)

            # White bar should use max value
            scalebar!(img, 50; color=:white, position=:br)
            @test any(img .== 1e10)

            # Black bar should use 0
            img2 = fill(1e10, 512, 512)
            scalebar!(img2, 50; color=:black, position=:br)
            @test any(img2 .== 0.0)
        end
    end

    @testset "Auto-calculation edge cases" begin

        @testset "Image width not divisible by 5" begin
            # Width 513 - auto length should still round to nearest 5
            img = RGB.(fill(0.5, 512, 513))
            result = scalebar(img; position=:br)

            # 10% of 513 = 51.3, rounded to nearest 5 = 50
            @test result.pixel_length == 50
        end

        @testset "Very small auto-calculated width" begin
            img = RGB.(fill(0.5, 512, 512))
            # Length 14 -> 20% = 2.8 -> max(3, round(2.8)) = 3
            result = scalebar(img; length=14, position=:br)

            # Width should be at least 3
            # We can't directly check width, but bar should exist
            @test any(result.image .== RGB(1.0, 1.0, 1.0))
        end

        @testset "Physical length rounding to nice values" begin
            img = RGB.(fill(0.5, 512, 512))

            # Test auto-calculation with different pixel sizes
            result1 = scalebar(img, 0.123; units="μm")
            # Should round to nice value
            @test result1.physical_length > 0

            result2 = scalebar(img, 2.7; units="μm")
            @test result2.physical_length > 0
        end
    end
end
