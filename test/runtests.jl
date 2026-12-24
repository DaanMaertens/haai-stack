using Haai
using Test
using Aqua
using JET

@testset "Haai" begin
    @testset "Aqua" begin
        Aqua.test_all(Haai)
    end

    include("worktree_paths.jl")

    @testset "JET" begin
        @test_opt Haai.isinworktree("/tmp/repo/file.jl", "/tmp/repo")
    end
end
