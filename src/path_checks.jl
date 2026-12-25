
"""
Return whether a write to `path` would land inside the worktree `root`, after following symlinks.
A relative `path` is resolved against `root`, which must exist. Throws `TooManySymlinksError`
on a symlink loop, `Base.IOError` for an unreadable directory on the way, and `ArgumentError`
for a `path` containing a NUL byte.
"""
function isinworktree(path::AbstractString, root::AbstractString)::Bool
    resolved_root = realpath(root)
    abs_path = joinpath(resolved_root, path)

    path_parts = splitpath(abs_path)
    
    hopcount = 0
    current_path = resolved_root
    while !isempty(path_parts)
        path_to_check = joinpath(current_path,popfirst!(path_parts))
        if islink(path_to_check)
            hopcount +=1
            prepend!(path_parts,splitpath(readlink(path_to_check)))
        else
            current_path = normpath(path_to_check)
        end

        if hopcount > MAX_SYMLINK_HOPS
            throw(TooManySymlinksError(String(path)))
        end
    end

    return containspath(current_path, resolved_root)
end

"""
The same limit on symlinks followed for one path as the Linux kernel, so loops end.
"""
const MAX_SYMLINK_HOPS = 40

"""
Thrown when a path leads through more than `MAX_SYMLINK_HOPS` symlinks, which usually means a
symlink loop.
"""
struct TooManySymlinksError <: Exception
    path::String
end

function Base.showerror(io::IO, e::TooManySymlinksError)
    return print(io, "more than $MAX_SYMLINK_HOPS symlinks followed from ", e.path)
end

"""
Return whether `path` is `root` or lies below it, comparing whole path parts. Both paths must
already be absolute and fully resolved.
"""
function containspath(path::AbstractString, root::AbstractString)::Bool    
    path_parts = splitpath(path)
    root_parts = splitpath(root)
    if length(path_parts) < length(root_parts)
        return false
    end
    for (path_part, root_part) in zip(path_parts, root_parts)
        if path_part != root_part
            return false
        end
    end
    return true
end