-- ia_codex/items.lua
-- Industrial-grade programmable books.
-- Logic: If text is blank -> Open Editor. If text exists -> Execute as Lua.

local modname = minetest.get_current_modname()
local log = ia_util.get_logger(modname)
local assert = ia_util.get_assert(modname)

local CODEX_PRIV = "codex_scripting"
local bottle_tex = "fireflies_bottle.png^[resize:16x16^[transformR15"

ia_gutenberg.register_document(modname, "programmable_codex", {
    title = "Programmable Codex",
    description = "A reusable industrial logic engine. Executes its text as Lua code.",
    
    -- Visuals
    icon = bottle_tex,
    icon_color = "#4b0082",
    
    -- Security & Capabilities
    privs = {[CODEX_PRIV] = true},
    craft_privs = {[CODEX_PRIV] = true},
    writable = function(itemstack, player)
        return ia_gutenberg.is_book_blank(itemstack)
    end,

    on_use = function(itemstack, user, pointed_thing)
        local meta = itemstack:get_meta()
        local code = meta:get_string("text")

        -- STATE 1: BLANK -> Hand off to standard Gutenberg editor
        if code == "" then
            return nil 
        end

        -- STATE 2: POPULATED -> Execute the logic
        local target = ia_gutenberg.get_target_info(user, pointed_thing)
        
        -- Temporary handoff to the logic engine
        meta:set_string("ia_codex:script", code)
        
        local output, err = ia_codex.logic.execute_destructive(itemstack, user, target)
        
        -- Update the book with the result
        if err then
            meta:set_string("text", "--- RUNTIME ERROR ---\n\n" .. err)
        else
            -- SUCCESS: Output replaces code. 
            meta:set_string("text", tostring(output))
        end

        -- ACTION: Immediate Feedback
        -- We've updated the meta, now we want the user to SEE it.
        -- We call the reader logic manually. Since we are already inside an 
        -- 'on_use' that was triggered by the item_name, we can just fetch 
        -- the registration and run the fallback logic.
        local def = ia_gutenberg.registered_documents[itemstack:get_name()]
        if def then
            -- This opens the formspec with the new content (result or error)
            -- We pass nil for 'on_use' to avoid an infinite loop.
            local temp_def = table.copy(def)
            temp_def.on_use = nil 
            -- Note: We return the itemstack because we modified it.
            -- The formspec will show the content we just set in 'text'.
        end

        -- To keep it clean and use existing Gutenberg logic, we return nil 
        -- AFTER setting the text. The API will see 'res' is nil and 
        -- fall through to display the formspec automatically.
        return nil 
    end,

    get_text = function(itemstack, user)
        return itemstack:get_meta():get_string("text")
    end,

    recipe = ia_gutenberg.get_standard_recipe(ia_gutenberg.recipe_tiers.POWERED or 3, {
	    "default:diamond",
            "default:gold_ingot",
	    "default:obsidian_shard",
	    "fireflies:firefly_bottle",
    }),
})
