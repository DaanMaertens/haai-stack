# toolnames that are considered file writers
const FILE_WRITERS = ("write", "edit", "notebookedit")

# nametags of the tool input
const toolcalltag = "tool_input"
const filewritepathtag = ("notebook_path", "file_path")

"""
The tool use a hook call is about, holding only the input that Haai checks.
"""
abstract type ToolCall end

"""
A call to one of the `FILE_WRITERS` tools, which writes to the file at `path`.
"""
@tags struct FileWrite <: ToolCall
    path::String & (json=(name=filewritepathtag,),)
end

"""
A call to a tool that Haai allows without checking its input.
"""
struct UncheckedCall <: ToolCall end

"""
The hook call sent before a tool runs. `hookcall.path` is short for `hookcall.toolcall.path`.
"""
@tags struct PreToolUse{T<:ToolCall} <: HookCall
    session_id::String
    toolcall::T & (json=(name=toolcalltag,),)
end
const UncheckedHook = PreToolUse{UncheckedCall}

function Base.getproperty(hookcall::PreToolUse, sym::Symbol)
    if sym == :path
        return getproperty(hookcall.toolcall, sym)
    else
        return getfield(hookcall, sym)
    end
end

"""
Return the `PreToolUse` type to parse `json`, a call to the tool `toolname`, into. Throws
`MalformedHookCall` when the tool name or input is missing, or a file write has more than one path
field.
"""
function pretoolusetype(toolname, json)
    missingtags = String[]
    if isnothing(toolname)
        push!(missingtags, toolnametag)
    end
    if !(Symbol(toolcalltag) in propertynames(json))
        push!(missingtags, toolcalltag)
    end
    if !isempty(missingtags)
        throw(MalformedHookCall(pretooluse; missingtags))
    end

    if toolname in FILE_WRITERS
        checksinglepath(getproperty(json, Symbol(toolcalltag)))
        return PreToolUse{FileWrite}
    else
        return PreToolUse{UncheckedCall}
    end
end

"""
Throw `MalformedHookCall` when `toolinput` has more than one of the `filewritepathtag` fields, because
parsing would keep only the last one.
"""
function checksinglepath(toolinput)
    fields = propertynames(toolinput)
    pathtags = String[tag for tag in filewritepathtag if Symbol(tag) in fields]
    if length(pathtags) > 1
        throw(MalformedHookCall(pretooluse; conflictingtags=pathtags))
    end
    return nothing
end

handlehook(::UncheckedHook, cwd::AbstractString) = nothing

"""
Throw `WriteOutsideWorktree` unless the file is inside the git worktree that contains `cwd`. A relative
path is resolved against `cwd`.
"""
function handlehook(hookcall::PreToolUse{FileWrite}, cwd::AbstractString)
    worktree_path = getworktreeroot(cwd)
    if !isinworktree(joinpath(cwd, hookcall.path), worktree_path)
        throw(WriteOutsideWorktree(hookcall.path, worktree_path))
    end
    return nothing
end
