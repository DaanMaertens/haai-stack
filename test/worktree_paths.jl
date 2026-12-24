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
    @testset "an existing file inside the root is inside" begin
        worktree_fixture() do root, _
            @test Haai.isinworktree(joinpath(root, "src", "main.jl"), root)
        end
    end

    @testset "a new file in directories that don't exist yet is inside" begin
        worktree_fixture() do root, _
            @test Haai.isinworktree(joinpath(root, "new", "deeper", "file.jl"), root)
        end
    end

    @testset "the root itself is inside" begin
        worktree_fixture() do root, _
            @test Haai.isinworktree(root, root)
        end
    end

    @testset "a path elsewhere on disk is outside" begin
        worktree_fixture() do root, outside
            @test !Haai.isinworktree(joinpath(outside, "file.txt"), root)
        end
    end

    @testset "a sibling whose name starts with the root's name is outside" begin
        worktree_fixture() do root, _
            @test !Haai.isinworktree(root * "-evil/file.txt", root)
        end
    end

    @testset "`..` that climbs out of the root is outside" begin
        worktree_fixture() do root, _
            @test !Haai.isinworktree(joinpath(root, "src", "..", "..", "outside", "x"), root)
        end
    end

    @testset "`..` that stays within the root is inside" begin
        worktree_fixture() do root, _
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

    @testset "a write through a symlinked directory that leaves the root is outside" begin
        worktree_fixture() do root, outside
            symlink(outside, joinpath(root, "escape"))
            @test !Haai.isinworktree(joinpath(root, "escape", "file.txt"), root)
        end
    end

    @testset "`..` after a symlinked directory climbs from the link's target" begin
        worktree_fixture() do root, outside
            symlink(outside, joinpath(root, "escape"))
            # The kernel resolves `escape` first, so this lands in base/, not in root/.
            @test !Haai.isinworktree(joinpath(root, "escape", "..", "stolen.txt"), root)
        end
    end

    @testset "a symlinked file pointing out of the root is outside" begin
        worktree_fixture() do root, outside
            target = joinpath(outside, "secret.txt")
            touch(target)
            symlink(target, joinpath(root, "innocent.txt"))
            @test !Haai.isinworktree(joinpath(root, "innocent.txt"), root)
        end
    end

    @testset "a symlink pointing at a file that doesn't exist yet outside the root is outside" begin
        worktree_fixture() do root, outside
            symlink(joinpath(outside, "later.txt"), joinpath(root, "dangling.txt"))
            @test !Haai.isinworktree(joinpath(root, "dangling.txt"), root)
        end
    end

    @testset "`..` after a directory that doesn't exist yet climbs out" begin
        worktree_fixture() do root, _
            # Write creates `new/`, but the path is normalised first, so this lands in outside/.
            path = joinpath(root, "new", "..", "..", "outside", "x")
            @test !Haai.isinworktree(path, root)
        end
    end

    @testset "a dangling symlink's relative target is read from the link's directory" begin
        worktree_fixture() do root, _
            symlink(joinpath("..", "outside", "later.txt"), joinpath(root, "escape.txt"))
            # From src/, the same target would wrongly point inside the root.
            cd(joinpath(root, "src")) do
                @test !Haai.isinworktree(joinpath(root, "escape.txt"), root)
            end
        end
    end

    @testset "a chain of dangling symlinks is followed to its end" begin
        worktree_fixture() do root, outside
            symlink(joinpath(outside, "x"), joinpath(root, "second"))
            symlink(joinpath(root, "second"), joinpath(root, "first"))
            @test !Haai.isinworktree(joinpath(root, "first"), root)
        end
    end

    @testset "a dangling symlink with a relative target inside the root is inside" begin
        worktree_fixture() do root, _
            symlink("later.txt", joinpath(root, "pending.txt"))
            @test Haai.isinworktree(joinpath(root, "pending.txt"), root)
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
