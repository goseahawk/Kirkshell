-- A small JSON reader, enough for Kirkshell's own settings files.
-- json.decode(text) returns the value, or nil and a message.
-- json.read(path) does the same for a file (nil if it is missing).

local M = {}

local escapes = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }

local function utf8_char(code)
    if code < 0 or code > 0x10FFFF then return "?" end
    return utf8.char(code)
end

function M.decode(text)
    if type(text) ~= "string" then return nil, "not text" end
    local pos = 1

    local function fail(what)
        error({ json = what .. " at character " .. pos }, 0)
    end

    local function skip()
        pos = text:find("[^ \t\r\n]", pos) or (#text + 1)
    end

    local value

    local function str()
        pos = pos + 1 -- opening quote
        local out = {}
        while true do
            local s, e = text:find('["\\]', pos)
            if not s then fail("unfinished text") end
            table.insert(out, text:sub(pos, s - 1))
            if text:sub(s, s) == '"' then
                pos = e + 1
                break
            end
            local c = text:sub(s + 1, s + 1)
            if c == "u" then
                local hex = text:sub(s + 2, s + 5)
                if not hex:match("^%x%x%x%x$") then fail("bad \\u escape") end
                local code = tonumber(hex, 16)
                local next_pos = s + 6
                -- a surrogate pair
                if code >= 0xD800 and code <= 0xDBFF and text:sub(next_pos, next_pos + 1) == "\\u" then
                    local low = tonumber(text:sub(next_pos + 2, next_pos + 5), 16)
                    if low and low >= 0xDC00 and low <= 0xDFFF then
                        code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)
                        next_pos = next_pos + 6
                    end
                end
                table.insert(out, utf8_char(code))
                pos = next_pos
            elseif escapes[c] then
                table.insert(out, escapes[c])
                pos = s + 2
            else
                fail("bad escape")
            end
        end
        return table.concat(out)
    end

    local function num()
        local s, e = text:find("^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
        if not s then fail("bad number") end
        local n = tonumber(text:sub(s, e))
        if n == nil then fail("bad number") end
        pos = e + 1
        return n
    end

    local function arr()
        pos = pos + 1
        local out = {}
        skip()
        if text:sub(pos, pos) == "]" then
            pos = pos + 1
            return out
        end
        while true do
            table.insert(out, value())
            skip()
            local c = text:sub(pos, pos)
            pos = pos + 1
            if c == "]" then return out end
            if c ~= "," then fail("expected , or ]") end
        end
    end

    local function obj()
        pos = pos + 1
        local out = {}
        skip()
        if text:sub(pos, pos) == "}" then
            pos = pos + 1
            return out
        end
        while true do
            skip()
            if text:sub(pos, pos) ~= '"' then fail("expected a name") end
            local k = str()
            skip()
            if text:sub(pos, pos) ~= ":" then fail("expected :") end
            pos = pos + 1
            out[k] = value()
            skip()
            local c = text:sub(pos, pos)
            pos = pos + 1
            if c == "}" then return out end
            if c ~= "," then fail("expected , or }") end
        end
    end

    value = function()
        skip()
        local c = text:sub(pos, pos)
        if c == "{" then return obj() end
        if c == "[" then return arr() end
        if c == '"' then return str() end
        if c == "-" or c:match("%d") then return num() end
        if text:sub(pos, pos + 3) == "true" then
            pos = pos + 4
            return true
        end
        if text:sub(pos, pos + 4) == "false" then
            pos = pos + 5
            return false
        end
        if text:sub(pos, pos + 3) == "null" then
            pos = pos + 4
            return nil
        end
        fail("unexpected " .. (c == "" and "end" or ("'" .. c .. "'")))
    end

    local ok, result = pcall(function()
        local v = value()
        skip()
        if pos <= #text then fail("extra text") end
        return v
    end)
    if ok then return result end
    if type(result) == "table" and result.json then return nil, result.json end
    return nil, tostring(result)
end

function M.read(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local text = f:read("a")
    f:close()
    return M.decode(text)
end

return M
