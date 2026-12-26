# universal interface for all calls and tool, expanded as needed

# constants to avoid magic numbers
const exitcode_allow = 0
const exitcode_error = 1
const exitcode_block = 2

# toolnames that are considered file writers
const FILE_WRITERS = ("write", "edit", "notebookedit")

# supported hook names
const pretooluse = "pretooluse"

# nametags of hook and tool names
const hooknametag = "hook_event_name"
const toolcalltag = "tool_input"
const toolnametag = "tool_name"
const filewritepathtag = ("notebook_path", "file_path")

"""
A call from the agent host to a hook, with one subtype per hook event.
"""
abstract type HookCall end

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
Return `name` in lower case without `_` and `-`, so that spelling variants of a hook or tool name
compare equal. `nothing` stays `nothing`.
"""
function cleanname(name::AbstractString)
    return replace(lowercase(name), "_" => "", "-" => "")
end
cleanname(name::Nothing) = name

"""
The cleaned hook and tool names of a hook call, read first to choose the type to parse it into.
`toolname` is `nothing` for a call without a tool.
"""
@kwarg struct HookCallNames
    hookname::String & (json=(name=hooknametag,),)
    toolname::Union{String,Nothing} = nothing & (json=(name=toolnametag,),)

    function HookCallNames(hookname::AbstractString, toolname)
        return new(cleanname(hookname), cleanname(toolname))
    end
end
"""
Return the concrete `HookCall` type to parse `json` into. Throws `UnknownHookCall` for an unsupported
event and `MalformedHookCall` for a `PreToolUse` call without a tool name.
"""
function gethooktype(json)
    callnames = JSON.parse(json, HookCallNames)
    if callnames.hookname == pretooluse
        if isnothing(callnames.toolname)
            throw(MalformedHookCall(pretooluse, toolnametag))
        end
        return if callnames.toolname in FILE_WRITERS
            PreToolUse{FileWrite}
        else
            PreToolUse{UncheckedCall}
        end
    else
        throw(UnknownHookCall(callnames.hookname))
    end
end
StructUtils.@choosetype HookCall gethooktype

"""
Read one hook call as JSON from `inputstream` and return the exit code that allows or blocks it.
Any failure blocks the call, with the reason written to `errorstream`.
"""
function handlehook(inputstream::IO, errorstream::IO, cwd::AbstractString)
    try
        return handlehook(JSON.parse(inputstream, HookCall), errorstream, cwd)
    catch e
        if e isa HookCallException
            showerror(errorstream, e)
        else
            print(
                errorstream,
                "Blocked: haai couldn't check this hook call. The hook input may be invalid, ",
                "or the working directory may not be in a git worktree.",
            )
        end
        return exitcode_block
    end
end

handlehook(::UncheckedHook, errorstream::IO, cwd::AbstractString) = exitcode_allow

"""
Allow a file write only inside the git worktree that contains `cwd`.
"""
function handlehook(hookcall::PreToolUse{FileWrite}, errorstream::IO, cwd::AbstractString)
    # find out git worktree path
    worktree_path = getworktreeroot(cwd)
    if isinworktree(hookcall.path, worktree_path)
        return exitcode_allow
    else
        print(
            errorstream,
            "$(pretooluse) blocked because the tool's write path: $(hookcall.path)",
            "is outside the current worktree: $(worktree_path)",
        )
        return exitcode_block
    end
end
