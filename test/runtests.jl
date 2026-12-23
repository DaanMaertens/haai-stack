using Haai
using Test
using Aqua

@testset "Haai" begin
    @testset "Aqua" begin
        Aqua.test_all(Haai)
    end
end
