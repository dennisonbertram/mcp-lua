#!/usr/bin/env lua

-- Simple Demo MCP Server
-- Demonstrates basic MCP protocol implementation with stdio transport

package.path = package.path .. ";./lua-mcp/src/?.lua"

local json = require("mcp.foundation.json")
local json_rpc = require("mcp.protocol.json_rpc")
local StdioTransport = require("mcp.transport.stdio")

-- Demo MCP Server
local DemoServer = {}
DemoServer.__index = DemoServer

function DemoServer:new()
    local self = setmetatable({}, DemoServer)
    
    -- Initialize stdio transport
    self.transport = StdioTransport:new()
    self.transport:connect()  -- Connect the transport
    
    -- Server info
    self.server_info = {
        name = "demo-mcp-server",
        version = "1.0.0"
    }
    
    -- Available tools
    self.tools = {
        {
            name = "add",
            description = "Add two numbers",
            inputSchema = {
                type = "object",
                properties = {
                    a = { type = "number", description = "First number" },
                    b = { type = "number", description = "Second number" }
                },
                required = {"a", "b"}
            }
        },
        {
            name = "echo",
            description = "Echo back the input message",
            inputSchema = {
                type = "object",
                properties = {
                    message = { type = "string", description = "Message to echo" }
                },
                required = {"message"}
            }
        },
        {
            name = "get_time",
            description = "Get the current time",
            inputSchema = {
                type = "object",
                properties = {}
            }
        }
    }
    
    -- Available resources
    self.resources = {
        {
            uri = "demo://welcome",
            name = "Welcome Message",
            description = "A welcome message from the demo server",
            mimeType = "text/plain"
        },
        {
            uri = "demo://config",
            name = "Server Configuration",
            description = "Current server configuration",
            mimeType = "application/json"
        }
    }
    
    -- Available prompts
    self.prompts = {
        {
            name = "greeting",
            description = "Generate a greeting message",
            arguments = {
                {
                    name = "name",
                    description = "Name to greet",
                    required = true
                }
            }
        }
    }
    
    return self
end

function DemoServer:handle_message(message)
    local method = json_rpc.get_method(message)
    local params = json_rpc.get_params(message) or {}
    local id = json_rpc.get_id(message)
    
    io.stderr:write("Handling method: " .. (method or "nil") .. "\n")
    
    -- Handle different methods
    if method == "initialize" then
        return json_rpc.create_response({
            protocolVersion = "2024-11-05",
            capabilities = {
                tools = {
                    listSupported = true,
                    callSupported = true
                },
                resources = {
                    listSupported = true,
                    readSupported = true
                },
                prompts = {
                    listSupported = true,
                    getSupported = true
                }
            },
            serverInfo = self.server_info
        }, id)
        
    elseif method == "tools/list" then
        return json_rpc.create_response({
            tools = self.tools
        }, id)
        
    elseif method == "tools/call" then
        local tool_name = params.name
        local args = params.arguments or {}
        
        if tool_name == "add" then
            local result = args.a + args.b
            return json_rpc.create_response({
                content = {
                    {
                        type = "text",
                        text = string.format("%g + %g = %g", args.a, args.b, result)
                    }
                },
                isError = false
            }, id)
        elseif tool_name == "echo" then
            return json_rpc.create_response({
                content = {
                    {
                        type = "text",
                        text = "Echo: " .. args.message
                    }
                },
                isError = false
            }, id)
        elseif tool_name == "get_time" then
            return json_rpc.create_response({
                content = {
                    {
                        type = "text",
                        text = "Current time: " .. os.date("%Y-%m-%d %H:%M:%S")
                    }
                },
                isError = false
            }, id)
        else
            return json_rpc.create_error_response(
                json_rpc.create_error(
                    json_rpc.ErrorCodes.INVALID_PARAMS,
                    "Unknown tool: " .. tool_name
                ),
                id
            )
        end
        
    elseif method == "resources/list" then
        return json_rpc.create_response({
            resources = self.resources
        }, id)
        
    elseif method == "resources/read" then
        local uri = params.uri
        
        if uri == "demo://welcome" then
            return json_rpc.create_response({
                contents = {
                    {
                        uri = uri,
                        mimeType = "text/plain",
                        text = "Welcome to the Demo MCP Server!\n\nThis is a simple demonstration of the MCP protocol."
                    }
                }
            }, id)
        elseif uri == "demo://config" then
            return json_rpc.create_response({
                contents = {
                    {
                        uri = uri,
                        mimeType = "application/json",
                        text = json.encode({
                            server = self.server_info,
                            tools_count = #self.tools,
                            resources_count = #self.resources,
                            prompts_count = #self.prompts
                        })
                    }
                }
            }, id)
        else
            return json_rpc.create_error_response(
                json_rpc.create_error(
                    json_rpc.ErrorCodes.INVALID_PARAMS,
                    "Resource not found: " .. uri
                ),
                id
            )
        end
        
    elseif method == "prompts/list" then
        return json_rpc.create_response({
            prompts = self.prompts
        }, id)
        
    elseif method == "prompts/get" then
        local name = params.name
        local args = params.arguments or {}
        
        if name == "greeting" then
            local user_name = args.name or "User"
            return json_rpc.create_response({
                messages = {
                    {
                        role = "user",
                        content = {
                            type = "text",
                            text = string.format("Please greet %s in a friendly way.", user_name)
                        }
                    }
                }
            }, id)
        else
            return json_rpc.create_error_response(
                json_rpc.create_error(
                    json_rpc.ErrorCodes.INVALID_PARAMS,
                    "Prompt not found: " .. name
                ),
                id
            )
        end
        
    else
        return json_rpc.create_error_response(
            json_rpc.create_error(
                json_rpc.ErrorCodes.METHOD_NOT_FOUND,
                "Method not found: " .. (method or "nil")
            ),
            id
        )
    end
end

function DemoServer:run()
    io.stderr:write("Demo MCP Server starting...\n")
    io.stderr:write("Waiting for messages on stdin...\n")
    
    -- Main message loop
    while true do
        -- Read message from stdin
        local line = io.stdin:read("*l")
        if not line then
            io.stderr:write("EOF received, shutting down\n")
            break
        end
        
        -- Skip empty lines
        if line ~= "" then
            io.stderr:write("Received: " .. line .. "\n")
            
            -- Parse the message
            local success, message = pcall(json_rpc.parse, line)
            if not success then
                io.stderr:write("Failed to parse JSON-RPC: " .. tostring(message) .. "\n")
                local error_response = json_rpc.create_error_response(
                    json_rpc.create_error(
                        json_rpc.ErrorCodes.PARSE_ERROR,
                        "Parse error"
                    ),
                    nil
                )
                self.transport:send(error_response)
            else
                -- Handle the message
                local response = self:handle_message(message)
                if response then
                    io.stderr:write("Sending response: " .. json.encode(response) .. "\n")
                    self.transport:send(response)
                end
            end
        end
    end
    
    io.stderr:write("Server shutdown\n")
end

-- Main execution
local function main()
    -- Create and run the server
    local server = DemoServer:new()
    server:run()
end

-- Run if executed directly
if arg and arg[0]:match("demo_mcp_server%.lua$") then
    main()
end

return DemoServer