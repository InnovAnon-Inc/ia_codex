-- ia_codex/logic.lua
local modname = minetest.get_current_modname()
local log = ia_util.get_logger(modname)

ia_codex.logic = {}

function ia_codex.logic.get_safe_env(user, target)
    -- We provide the full API, but alias the most common tables for convenience
    return {
        -- The "God" Tables
        minetest = minetest,
        core = minetest, -- Alias used in many internal scripts
        
        -- Standard Lua Libraries
        math = math,
        table = table,
        string = string,
        vector = vector,
        pairs = pairs,
        ipairs = ipairs,
        tostring = tostring,
        tonumber = tonumber,
        type = type,
        
        -- Context Injection
        user = user, -- The player object itself
        player_name = user:get_player_name(),
        pos = user:get_pos(),
        target = target, -- Information about what you're pointing at
        
        -- Helpers
        print = function(msg) 
            minetest.chat_send_player(user:get_player_name(), "[Codex] " .. tostring(msg)) 
        end,
        log = function(msg)
            minetest.chat_send_player(user:get_player_name(), "[Codex] " .. tostring(msg))
        end,
    }
end

function ia_codex.logic.execute_destructive(itemstack, user, target)
    local meta = itemstack:get_meta()
    local code = meta:get_string("ia_codex:script")
    
    -- We've removed the "blank" error here because the item logic 
    -- in items.lua handles the blank-state redirect.
    if code == "" then return nil, "Logic buffer empty." end

    -- Load the string as a function
    local chunk, err = loadstring(code)
    if not chunk then return nil, "Syntax Error: " .. err end
    
    -- Inject the environment (The full Minetest API)
    setfenv(chunk, ia_codex.logic.get_safe_env(user, target))

    -- We still use a coroutine to prevent a "while true do end" from 
    -- locking the entire server CPU.
    local co = coroutine.create(chunk)
    debug.sethook(co, function()
        error("Instruction Limit Exceeded! (Infinite loop protection)")
    end, "", 500000) -- Increased limit for heavy 'minetest' API calls

    local success, result = coroutine.resume(co)
    debug.sethook(co, nil) 

    -- Cleanup the temporary script handoff
    meta:set_string("ia_codex:script", "")
    
    if not success then
        return nil, "RUNTIME ERROR: " .. tostring(result)
    end

    -- If the user returned a value, that becomes the book's new text.
    -- Otherwise, we return a default completion message.
    return result or "" -- "--- LOGIC EXECUTED SUCCESSFULLY ---"
end
