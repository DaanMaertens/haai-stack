using Haai
using Test

# Builds real git worktrees, because the hook asks git for the root:
#   base/repo/       the main worktree, with src/
#   base/linked/     a second worktree of the same repo
#   base/outside/    not in any repo
function git_fixture(f)
    mktempdir() do dir
        base = realpath(dir)
        repo = joinpath(base, "repo")
        linked = joinpath(base, "linked")
        outside = joinpath(base, "outside")
        mkpath(joinpath(repo, "src"))
        mkpath(outside)
        git = `git -C $repo -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false`
        run(`$git init --quiet`)
        run(`$git commit --quiet --allow-empty -m init`)
        run(`$git worktree add --quiet --detach $linked`)
        return f(repo, linked, outside)
    end
end

# The JSON Claude Code sends, cut down to a few of its fields.
function hook_json(tool, tool_input)
    return """
    {
      "session_id": "abc123",
      "hook_event_name": "PreToolUse",
      "tool_name": "$tool",
      "tool_input": $tool_input
    }
    """
end

write_json(path) = hook_json("Write", """{"file_path": "$path", "content": "x"}""")

# Runs the hook in `dir` and returns its exit code and what it wrote to the error stream.
function run_hook(json, dir)
    err = IOBuffer()
    code = Haai.handlehook(IOBuffer(json), err, dir)
    return (; code, message=String(take!(err)))
end

@testset "PreToolUse hook" begin
    @testset "a write inside the worktree is allowed silently" begin
        git_fixture() do repo, _, _
            result = run_hook(write_json(joinpath(repo, "src", "new.jl")), repo)
            @test result.code == 0
            @test isempty(result.message)
        end
    end

    @testset "a write outside is blocked, naming the path and the worktree" begin
        git_fixture() do repo, _, outside
            path = joinpath(outside, "file.txt")
            result = run_hook(write_json(path), repo)
            @test result.code == 2
            @test occursin(path, result.message)
            @test occursin(repo, result.message)
        end
    end

    @testset "every file-writing tool is checked" begin
        git_fixture() do repo, _, outside
            for (tool, field) in [
                ("Write", "file_path"),
                ("Edit", "file_path"),
                ("NotebookEdit", "notebook_path"),
            ]
                inside_json = hook_json(tool, """{"$field": "$(joinpath(repo, "a"))"}""")
                outside_json = hook_json(
                    tool, """{"$field": "$(joinpath(outside, "a"))"}"""
                )
                @test run_hook(inside_json, repo).code == 0
                @test run_hook(outside_json, repo).code == 2
            end
        end
    end

    @testset "other tools are allowed" begin
        git_fixture() do repo, _, outside
            read_json = hook_json("Read", """{"file_path": "$(joinpath(outside, "a"))"}""")
            @test run_hook(read_json, repo).code == 0
            @test run_hook(hook_json("Bash", """{"command": "ls"}"""), repo).code == 0
        end
    end

    @testset "from a subdirectory, the whole worktree is still writable" begin
        git_fixture() do repo, _, _
            result = run_hook(
                write_json(joinpath(repo, "README.md")), joinpath(repo, "src")
            )
            @test result.code == 0
        end
    end

    @testset "two worktrees of one repo can't write to each other" begin
        git_fixture() do repo, linked, _
            @test run_hook(write_json(joinpath(linked, "a")), linked).code == 0
            @test run_hook(write_json(joinpath(repo, "a")), linked).code == 2
            @test run_hook(write_json(joinpath(linked, "a")), repo).code == 2
        end
    end

    @testset "a write is blocked with a message when the check fails" begin
        git_fixture() do repo, _, outside
            loop = joinpath(repo, "loop")
            symlink(loop, loop)
            no_path = hook_json("Write", """{"content": "x"}""")
            for (json, dir) in [
                (write_json(loop), repo),
                (write_json(joinpath(outside, "a")), outside),  # no git worktree here
                (no_path, repo),
                ("""{"hook_event_name": "NoSuchEvent"}""", repo),
                ("{not json", repo),
                ("", repo),
            ]
                result = run_hook(json, dir)
                @test result.code == 2
                @test !isempty(result.message)
            end
        end
    end
end
