"""
Supertype of every exception that Haai defines.
"""
abstract type HaaiException <: Exception end

"""
Thrown when a path leads through more than `MAX_SYMLINK_HOPS` symlinks, which usually means a
symlink loop.
"""
struct TooManySymlinksError <: HaaiException
    path::String
end

function Base.showerror(io::IO, e::TooManySymlinksError)
    return print(io, "more than $MAX_SYMLINK_HOPS symlinks followed from ", e.path)
end

"""
Thrown when a hook call names an event that Haai does not handle.
"""
struct UnknownHookCall <: HaaiException
    hookname::String
end

function Base.showerror(io::IO, e::UnknownHookCall)
    return print(io, "Unknown hook call: ", e.hookname)
end

"""
Thrown when a hook call lacks JSON fields that its event needs (`missingtags`) or has fields that
can't be used together (`conflictingtags`).
"""
struct MalformedHookCall <: HaaiException
    hookname::String
    missingtags::Vector{String}
    conflictingtags::Vector{String}
end

function MalformedHookCall(hookname; missingtags=String[], conflictingtags=String[])
    return MalformedHookCall(hookname, missingtags, conflictingtags)
end

function Base.showerror(io::IO, e::MalformedHookCall)
    print(io, "Malformed hook call: ", e.hookname)
    if !isempty(e.missingtags)
        print(io, " has missing tags: ", join(e.missingtags, ", "))
    end
    if !isempty(e.conflictingtags)
        print(io, " has conflicting tags: ", join(e.conflictingtags, ", "))
    end
    return nothing
end

"""
Thrown when a tool call would write to `path`, which is outside the git worktree `root`.
"""
struct WriteOutsideWorktree <: HaaiException
    path::String
    root::String
end

function Base.showerror(io::IO, e::WriteOutsideWorktree)
    return print(
        io,
        "Blocked: the tool's write path ",
        e.path,
        " is outside the current worktree ",
        e.root,
    )
end

"""
The exceptions whose own message `handlehook` shows when it blocks a call.
"""
const HookCallException = Union{
    TooManySymlinksError,UnknownHookCall,MalformedHookCall,WriteOutsideWorktree
}
