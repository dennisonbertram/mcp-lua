#!/usr/bin/env lua

-- Test MCP Client
-- Simple client to test the MCP server via stdio

package.path = package.path .. ";./lua-mcp/src/?.lua"

local json = require("mcp.foundation.json")

-- Test client
local TestClient = {}
TestClient.__index = TestClient

function TestClient:new()
    local self = setmetatable({}, TestClient)
    self.message_id = 0
    return self
end

function TestClient:next_id()
    self.message_id = self.message_id + 1
    return self.message_id
end

function TestClient:send_message(message)
    local json_str = json.encode(message)
    print(json_str)
    io.stdout:flush()
end

function TestClient:test_initialize()
    self:send_message({
        jsonrpc = "2.0",
        method = "initialize",
        params = {
            protocolVersion = "2024-11-05",
            capabilities = {},
            clientInfo = {
                name = "test-client",
                version = "1.0.0"
            }
        },
        id = self:next_id()
    })
end

function TestClient:test_list_tools()
    self:send_message({
        jsonrpc = "2.0",
        method = "tools/list",
        params = {},
        id = self:next_id()
    })
end

function TestClient:test_call_add()
    self:send_message({
        jsonrpc = "2.0",
        method = "tools/call",
        params = {
            name = "add",
            arguments = {
                a = 5,
                b = 3
            }
        },
        id = self:next_id()
    })
end

function TestClient:test_call_echo()
    self:send_message({
        jsonrpc = "2.0",
        method = "tools/call",
        params = {
            name = "echo",
            arguments = {
                message = "Hello from test client!"
            }
        },
        id = self:next_id()
    })
end

function TestClient:test_call_get_time()
    self:send_message({
        jsonrpc = "2.0",
        method = "tools/call",
        params = {
            name = "get_time",
            arguments = {}
        },
        id = self:next_id()
    })
end

function TestClient:test_list_resources()
    self:send_message({
        jsonrpc = "2.0",
        method = "resources/list",
        params = {},
        id = self:next_id()
    })
end

function TestClient:test_read_resource()
    self:send_message({
        jsonrpc = "2.0",
        method = "resources/read",
        params = {
            uri = "demo://welcome"
        },
        id = self:next_id()
    })
end

function TestClient:test_list_prompts()
    self:send_message({
        jsonrpc = "2.0",
        method = "prompts/list",
        params = {},
        id = self:next_id()
    })
end

function TestClient:test_get_prompt()
    self:send_message({
        jsonrpc = "2.0",
        method = "prompts/get",
        params = {
            name = "greeting",
            arguments = {
                name = "Alice"
            }
        },
        id = self:next_id()
    })
end

-- Main execution
local function main()
    local client = TestClient:new()
    
    -- Get test to run from command line
    local test = arg[1]
    
    if not test then
        io.stderr:write("Usage: lua test_mcp_client.lua <test_name>\n")
        io.stderr:write("Available tests:\n")
        io.stderr:write("  initialize\n")
        io.stderr:write("  list_tools\n")
        io.stderr:write("  call_add\n")
        io.stderr:write("  call_echo\n")
        io.stderr:write("  call_get_time\n")
        io.stderr:write("  list_resources\n")
        io.stderr:write("  read_resource\n")
        io.stderr:write("  list_prompts\n")
        io.stderr:write("  get_prompt\n")
        io.stderr:write("  all (runs all tests in sequence)\n")
        os.exit(1)
    end
    
    if test == "all" then
        -- Run all tests in sequence
        client:test_initialize()
        client:test_list_tools()
        client:test_call_add()
        client:test_call_echo()
        client:test_call_get_time()
        client:test_list_resources()
        client:test_read_resource()
        client:test_list_prompts()
        client:test_get_prompt()
    elseif test == "initialize" then
        client:test_initialize()
    elseif test == "list_tools" then
        client:test_list_tools()
    elseif test == "call_add" then
        client:test_call_add()
    elseif test == "call_echo" then
        client:test_call_echo()
    elseif test == "call_get_time" then
        client:test_call_get_time()
    elseif test == "list_resources" then
        client:test_list_resources()
    elseif test == "read_resource" then
        client:test_read_resource()
    elseif test == "list_prompts" then
        client:test_list_prompts()
    elseif test == "get_prompt" then
        client:test_get_prompt()
    else
        io.stderr:write("Unknown test: " .. test .. "\n")
        os.exit(1)
    end
end

if arg and arg[0]:match("test_mcp_client%.lua$") then
    main()
end

return TestClient