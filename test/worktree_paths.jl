using Haai
using Test

# Builds a real directory layout, because symlinks and `..` only mean something on disk:
#   base/repo/            the worktree root
#   base/repo/src/main.jl
#   base/repo-evil/       a sibling whose name starts with the root's name
#   base/outside/         somewhere the agent must not write
function worktree_fixture(f)
    mktempdir() do base
        root = joinpath(base, "repo")
        mkpath(joinpath(root, "src"))
        touch(joinpath(root, "src", "main.jl"))
        mkpath(joinpath(base, "repo-evil"))
        outside = joinpath(base, "outside")
        mkpath(outside)
        f(root, outside)
    end
end

@testset "isinworktree" begin
    @testset "a path in the root, existing or not yet, is inside" begin
        worktree_fixture() do root, _
            @test Haai.isinworktree(root, root)
            @test Haai.isinworktree(joinpath(root, "src", "main.jl"), root)
            @test Haai.isinworktree(joinpath(root, "new", "deeper", "file.jl"), root)
        end
    end

    @testset "a path elsewhere is outside, even when its name starts with the root's" begin
        worktree_fixture() do root, outside
            @test !Haai.isinworktree(joinpath(outside, "file.txt"), root)
            @test !Haai.isinworktree(root * "-evil/file.txt", root)
        end
    end

    @testset "`..` is applied before the path is judged" begin
        worktree_fixture() do root, _
            @test !Haai.isinworktree(joinpath(root, "src", "..", "..", "outside", "x"), root)
            @test Haai.isinworktree(joinpath(root, "src", "..", "README.md"), root)
        end
    end

    @testset "a relative path is resolved against the root" begin
        worktree_fixture() do root, _
            @test Haai.isinworktree(joinpath("src", "main.jl"), root)
            @test !Haai.isinworktree(joinpath("..", "outside", "x"), root)
        end
    end

    @testset "a trailing slash on the root changes nothing" begin
        worktree_fixture() do root, outside
            @test Haai.isinworktree(joinpath(root, "src", "main.jl"), root * "/")
            @test !Haai.isinworktree(joinpath(outside, "x"), root * "/")
        end
    end

    @testset "a symlink pointing out of the root leads outside" begin
        worktree_fixture() do root, outside
            symlink(outside, joinpath(root, "escape"))
            @test !Haai.isinworktree(joinpath(root, "escape", "file.txt"), root)

            target = joinpath(outside, "secret.txt")
            touch(target)
            symlink(target, joinpath(root, "innocent.txt"))
            @test !Haai.isinworktree(joinpath(root, "innocent.txt"), root)

            symlink(joinpath(outside, "later.txt"), joinpath(root, "dangling.txt"))
            @test !Haai.isinworktree(joinpath(root, "dangling.txt"), root)
        end
    end

    @testset "`..` after a symlinked directory climbs from the link's target" begin
        worktree_fixture() do root, outside
            symlink(outside, joinpath(root, "escape"))
            # The kernel resolves `escape` first, so this lands in base/, not in root/.
            @test !Haai.isinworktree(joinpath(root, "escape", "..", "stolen.txt"), root)
        end
    end

    @testset "`..` after a directory that doesn't exist yet climbs out" begin
        worktree_fixture() do root, outside
            # Write creates `new/`, but the path is normalised first, so this lands in outside/.
            path = joinpath(root, "new", "..", "..", "outside", "x")
            @test !Haai.isinworktree(path, root)
            # The `..` brings back `escape`, which must still be followed.
            symlink(outside, joinpath(root, "escape"))
            @test !Haai.isinworktree(joinpath(root, "new", "..", "escape", "x"), root)
        end
    end

    @testset "a relative symlink target is read from the link's directory" begin
        worktree_fixture() do root, _
            symlink(joinpath("..", "outside", "later.txt"), joinpath(root, "escape.txt"))
            # From src/, the same target would wrongly point inside the root.
            cd(joinpath(root, "src")) do
                @test !Haai.isinworktree(joinpath(root, "escape.txt"), root)
            end

            symlink("later.txt", joinpath(root, "pending.txt"))
            @test Haai.isinworktree(joinpath(root, "pending.txt"), root)
        end
    end

    @testset "symlinks in a symlink's target are followed too" begin
        worktree_fixture() do root, outside
            symlink(joinpath(outside, "x"), joinpath(root, "second"))
            symlink(joinpath(root, "second"), joinpath(root, "first"))
            @test !Haai.isinworktree(joinpath(root, "first"), root)

            # `b` sits in the middle of the target, not at its end.
            symlink(outside, joinpath(root, "b"))
            symlink(joinpath("b", "file"), joinpath(root, "a"))
            @test !Haai.isinworktree(joinpath(root, "a"), root)
        end
    end

    @testset "a symlink loop throws instead of hanging" begin
        worktree_fixture() do root, _
            symlink(joinpath(root, "y"), joinpath(root, "x"))
            symlink(joinpath(root, "x"), joinpath(root, "y"))
            @test_throws Haai.TooManySymlinksError Haai.isinworktree(joinpath(root, "x"), root)
        end
    end

    @testset "a symlink inside the root pointing elsewhere inside is inside" begin
        worktree_fixture() do root, _
            symlink(joinpath(root, "src"), joinpath(root, "code"))
            @test Haai.isinworktree(joinpath(root, "code", "main.jl"), root)
        end
    end

    @testset "a root reached through a symlink still contains its files" begin
        worktree_fixture() do root, outside
            alias = joinpath(outside, "repo-alias")
            symlink(root, alias)
            @test Haai.isinworktree(joinpath(root, "src", "main.jl"), alias)
            @test Haai.isinworktree(joinpath(alias, "src", "main.jl"), root)
        end
    end
end
