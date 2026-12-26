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
Thrown when a hook call lacks JSON fields that its event needs. `missingtags` holds their names.
"""
struct MalformedHookCall <: HaaiException
    hookname::String
    missingtags::Vector{String}

    function MalformedHookCall(hookname::AbstractString, missingtags::AbstractString...)
        return new(hookname, String[missingtags...])
    end
end

function Base.showerror(io::IO, e::MalformedHookCall)
    return print(
        io,
        "Malformed hook call: ",
        e.hookname,
        " has missing tags: ",
        join(e.missingtags, ", "),
    )
end

"""
The exceptions whose own message `handlehook` shows when it blocks a call.
"""
const HookCallException = Union{TooManySymlinksError,UnknownHookCall,MalformedHookCall}
