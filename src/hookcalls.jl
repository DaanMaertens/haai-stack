# universal interface for all calls and tool, expanded as needed

# constants to avoid magic numbers
const exitcode_allow = 0
const exitcode_error = 1
const exitcode_block = 2

# supported hook names
const pretooluse = "pretooluse"

# nametags of hook and tool names
const hooknametag = "hook_event_name"
const toolnametag = "tool_name"

"""
A call from the agent host to a hook, with one subtype per hook event.
"""
abstract type HookCall end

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
event.
"""
function gethooktype(json)
    callnames = JSON.parse(json, HookCallNames)
    if callnames.hookname == pretooluse
        return pretoolusetype(callnames.toolname, json)
    else
        throw(UnknownHookCall(callnames.hookname))
    end
end
StructUtils.@choosetype HookCall gethooktype

"""
Read one hook call as JSON from `inputstream` and return the exit code that allows or blocks it. The
`handlehook` method for the parsed call throws to block. Any exception blocks the call, with the reason
written to `errorstream`.
"""
function handlehook(inputstream::IO, errorstream::IO, cwd::AbstractString)
    try
        handlehook(JSON.parse(inputstream, HookCall), cwd)
        return exitcode_allow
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
