using Haai
using Test
using Aqua
using JET

@testset "Haai" begin
    @testset "Aqua" begin
        Aqua.test_all(Haai)
    end

    include("worktree_paths.jl")
    include("pretooluse_hook.jl")

    @testset "JET" begin
        @test_opt Haai.isinworktree("/tmp/repo/file.jl", "/tmp/repo")
        # Only Haai's own code: running git goes through dynamic dispatch in Base.
        @test_opt target_modules = (Haai,) Haai.handlehook(
            IOBuffer(), IOBuffer(), "/tmp/repo"
        )
    end
end
