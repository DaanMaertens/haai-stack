"""
Return the root of the git worktree that contains `cwd`. Throws `ProcessFailedException` when `cwd`
is not in a git worktree, and `Base.IOError` when git can't be started.
"""
function getworktreeroot(cwd::AbstractString)
    cmd = Cmd(`git rev-parse --show-toplevel`; dir=cwd)
    return readchomp(pipeline(cmd; stderr=devnull))
end
