
"""
Return whether a write to `path` would land inside the worktree `root`, after following symlinks.
A relative `path` is resolved against `root`.
"""
function isinworktree(path::AbstractString, root::AbstractString)::Bool
    # catch some special cases explictly

    # resolve symlinks of root
    resolved_root = realpath(root)
    
    # cannot use abspath because it does not resolve symlinks correctly
    path_to_check = path
    if !isabspath(path)
        path_to_check = joinpath(root, path)        
    end

    resolved_path = resolvedangling(path_to_check)
    return containspath(resolved_path, resolved_root)
end

"""
Thrown when a function needs an abolute path to work correctly
"""
struct NeedsAbsPathError <: Exception
    path::String
end

function Base.showerror(io::IO, e::NeedsAbsPathError)
    return print(io, "path ", e.path, " needs to be an absolute path")
end

function resolvedangling(path::AbstractString)::String
    if !isabspath(path)
        throw(NeedsAbsPathError(String(path)))
    end
    removed_parts = String[]
    path_to_check = String(path)
    while !ispath(path_to_check) 
        path_to_check = resolvelink(path_to_check)

        pushfirst!(removed_parts,basename(path_to_check))
        path_to_check = dirname(path_to_check)
    end
    existing_path = realpath(path_to_check)
    return normpath(existing_path, removed_parts...)
end

"""
The same limit on symlinks in a row as the Linux kernel, so loops end.
"""
const MAX_SYMLINK_HOPS = 40

"""
Thrown when a path leads through more than `MAX_SYMLINK_HOPS` symlinks in a row, which usually
means a symlink loop.
"""
struct TooManySymlinksError <: Exception
    path::String
end

function Base.showerror(io::IO, e::TooManySymlinksError)
    return print(io, "more than $MAX_SYMLINK_HOPS symlinks in a row from ", e.path)
end

"""
Follow the absolute `path` while it is a symlink and return the first path that isn't one.
A relative target is read from the link's real directory, and `..` in a target is left for
the kernel or `realpath` to apply. Throws `TooManySymlinksError` on a loop.
"""
function resolvelink(path::AbstractString)
    current = String(path)
    for _ in 1:MAX_SYMLINK_HOPS
        islink(current) || return current
        current = joinpath(realpath(dirname(current)), readlink(current))
    end
    islink(current) && throw(TooManySymlinksError(String(path)))
    return current
end

"""
assumes fully resolved path, internal use only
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